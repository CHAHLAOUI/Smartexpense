from calendar import monthrange
from datetime import date
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import and_, func, or_, select
from sqlalchemy.orm import Session
from app.api.deps import current_user
from app.core.database import get_db
from app.models import Expense, User
from app.schemas import ExpenseCreate, ExpenseOut, ExpensePage, ExpenseUpdate

router = APIRouter(tags=['expenses'])


@router.get('/expenses', response_model=ExpensePage)
def list_expenses(
    q: str | None = Query(default=None, max_length=120),
    category: str | None = Query(default=None, max_length=60),
    start: date | None = None,
    end: date | None = None,
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=100, ge=1, le=500),
    user: User = Depends(current_user), db: Session = Depends(get_db),
) -> ExpensePage:
    conditions = [Expense.user_id == user.id]
    if category:
        conditions.append(Expense.category == category)
    if start:
        conditions.append(Expense.date >= start)
    if end:
        conditions.append(Expense.date <= end)
    if q:
        pattern = f'%{q.strip()}%'
        conditions.append(or_(Expense.title.ilike(pattern), Expense.merchant.ilike(pattern), Expense.category.ilike(pattern)))
    where = and_(*conditions)
    total = db.scalar(select(func.count()).select_from(Expense).where(where)) or 0
    items = db.scalars(select(Expense).where(where).order_by(Expense.date.desc(), Expense.created_at.desc()).offset(skip).limit(limit)).all()
    return ExpensePage(items=[ExpenseOut.model_validate(item) for item in items], total=total)


@router.post('/expenses', response_model=ExpenseOut, status_code=status.HTTP_201_CREATED)
def create_expense(payload: ExpenseCreate, user: User = Depends(current_user), db: Session = Depends(get_db)) -> Expense:
    item = Expense(user_id=user.id, **payload.model_dump())
    db.add(item)
    db.commit()
    db.refresh(item)
    return item


def _owned_expense(expense_id: str, user_id: str, db: Session) -> Expense:
    item = db.scalar(select(Expense).where(Expense.id == expense_id, Expense.user_id == user_id))
    if item is None:
        raise HTTPException(status_code=404, detail='Expense not found')
    return item


@router.get('/expenses/{expense_id}', response_model=ExpenseOut)
def get_expense(expense_id: str, user: User = Depends(current_user), db: Session = Depends(get_db)) -> Expense:
    return _owned_expense(expense_id, user.id, db)


@router.put('/expenses/{expense_id}', response_model=ExpenseOut)
def update_expense(expense_id: str, payload: ExpenseUpdate, user: User = Depends(current_user), db: Session = Depends(get_db)) -> Expense:
    item = _owned_expense(expense_id, user.id, db)
    for key, value in payload.model_dump(exclude_unset=True).items():
        setattr(item, key, value)
    db.commit()
    db.refresh(item)
    return item


@router.delete('/expenses/{expense_id}', status_code=status.HTTP_204_NO_CONTENT)
def delete_expense(expense_id: str, user: User = Depends(current_user), db: Session = Depends(get_db)) -> None:
    item = _owned_expense(expense_id, user.id, db)
    db.delete(item)
    db.commit()


@router.get('/analytics/summary')
def summary(user: User = Depends(current_user), db: Session = Depends(get_db)) -> dict:
    today = date.today()
    month_start = date(today.year, today.month, 1)
    previous_month = date(today.year, today.month - 1, 1) if today.month > 1 else date(today.year - 1, 12, 1)
    current_total = db.scalar(select(func.coalesce(func.sum(Expense.amount), 0)).where(Expense.user_id == user.id, Expense.date >= month_start)) or 0
    previous_total = db.scalar(select(func.coalesce(func.sum(Expense.amount), 0)).where(Expense.user_id == user.id, Expense.date >= previous_month, Expense.date < month_start)) or 0
    rows = db.execute(select(Expense.category, func.sum(Expense.amount)).where(Expense.user_id == user.id, Expense.date >= month_start).group_by(Expense.category)).all()
    categories = {category: float(total) for category, total in rows}
    day_rows = db.execute(select(Expense.date, func.sum(Expense.amount)).where(Expense.user_id == user.id, Expense.date >= month_start).group_by(Expense.date).order_by(Expense.date)).all()
    return {'period': month_start, 'total': float(current_total), 'previous_month_total': float(previous_total), 'categories': categories, 'daily': [{'date': day.isoformat(), 'total': float(total)} for day, total in day_rows]}
