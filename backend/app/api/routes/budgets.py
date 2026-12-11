from datetime import date
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session
from app.api.deps import current_user
from app.core.database import get_db
from app.models import Budget, User
from app.schemas import BudgetCreate, BudgetOut

router = APIRouter(prefix='/budgets', tags=['budgets'])


@router.get('', response_model=list[BudgetOut])
def list_budgets(period: date | None = None, user: User = Depends(current_user), db: Session = Depends(get_db)) -> list[Budget]:
    query = select(Budget).where(Budget.user_id == user.id)
    if period:
        query = query.where(Budget.period == period.replace(day=1))
    return list(db.scalars(query.order_by(Budget.period.desc(), Budget.category)).all())


@router.post('', response_model=BudgetOut, status_code=status.HTTP_201_CREATED)
def create_budget(payload: BudgetCreate, user: User = Depends(current_user), db: Session = Depends(get_db)) -> Budget:
    period = payload.period.replace(day=1)
    item = db.scalar(select(Budget).where(Budget.user_id == user.id, Budget.category == payload.category, Budget.period == period))
    if item:
        item.amount = payload.amount
        item.currency = payload.currency
    else:
        item = Budget(user_id=user.id, category=payload.category, amount=payload.amount, currency=payload.currency, period=period)
        db.add(item)
    db.commit()
    db.refresh(item)
    return item


@router.put('/{budget_id}', response_model=BudgetOut)
def update_budget(budget_id: str, payload: BudgetCreate, user: User = Depends(current_user), db: Session = Depends(get_db)) -> Budget:
    item = db.scalar(select(Budget).where(Budget.id == budget_id, Budget.user_id == user.id))
    if item is None:
        raise HTTPException(status_code=404, detail='Budget not found')
    item.category = payload.category
    item.amount = payload.amount
    item.currency = payload.currency
    item.period = payload.period.replace(day=1)
    db.commit()
    db.refresh(item)
    return item


@router.delete('/{budget_id}', status_code=status.HTTP_204_NO_CONTENT)
def delete_budget(budget_id: str, user: User = Depends(current_user), db: Session = Depends(get_db)) -> None:
    item = db.scalar(select(Budget).where(Budget.id == budget_id, Budget.user_id == user.id))
    if item is None:
        raise HTTPException(status_code=404, detail='Budget not found')
    db.delete(item)
    db.commit()
