import json
import logging
from contextlib import asynccontextmanager
from datetime import date, datetime, timezone
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from slowapi.errors import RateLimitExceeded
from slowapi.middleware import SlowAPIMiddleware
from slowapi import _rate_limit_exceeded_handler
from app.api.routes import ai, auth, budgets, expenses
from app.core.config import settings
from app.core.database import Base, SessionLocal, engine
from app.core.limiter import limiter
from app.core.security import hash_password
from app.models import Expense, User


class JsonFormatter(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        return json.dumps({'time': datetime.now(timezone.utc).isoformat(), 'level': record.levelname, 'logger': record.name, 'message': record.getMessage()})


logging.basicConfig(level=logging.INFO, handlers=[logging.StreamHandler()], force=True)
for handler in logging.getLogger().handlers:
    handler.setFormatter(JsonFormatter())
logger = logging.getLogger('smartexpense')


def seed_demo_account() -> None:
    if not settings.demo_mode:
        return
    with SessionLocal() as db:
        user = db.query(User).filter(User.email == settings.demo_email).first()
        if user is None:
            user = User(name='Salma Amrani', email=settings.demo_email, password_hash=hash_password(settings.demo_password))
            db.add(user)
            db.flush()
        if not db.query(Expense.id).filter(Expense.user_id == user.id).first():
            today = date.today()
            current = [
                ('Weekly groceries', 'Groceries', 428.50, 0, 'Marjane'),
                ('Coffee with Sara', 'Dining', 58.00, 1, 'Café Bloom'),
                ('Taxi ride', 'Transport', 42.00, 1, 'Careem'),
                ('Internet bill', 'Bills', 349.00, 3, 'Orange Maroc'),
                ('Pharmacy', 'Health', 127.75, 5, 'Pharmacie Centrale'),
                ('Lunch', 'Dining', 86.00, 6, 'La Table Verte'),
                ('Book', 'Shopping', 115.00, 8, 'Librairie Al Maarif'),
                ('Fuel', 'Transport', 320.00, 10, 'Afriquia'),
                ('Vegetables', 'Groceries', 94.00, 12, 'Marché Central'),
                ('Streaming', 'Entertainment', 79.00, 15, 'Subscription'),
                ('Household supplies', 'Shopping', 218.00, 18, 'Marjane'),
                ('Produce market', 'Groceries', 136.00, 20, 'Marché Central'),
            ]
            prior = date(today.year, today.month - 1, 1) if today.month > 1 else date(today.year - 1, 12, 1)
            previous = [
                ('Monthly groceries', 'Groceries', 1980.00, 3, 'Marjane'),
                ('Dining out', 'Dining', 720.00, 6, 'Casablanca Garden'),
                ('Transport', 'Transport', 515.00, 10, 'Careem'),
                ('Utilities', 'Bills', 1080.00, 14, 'Lydec'),
            ]
            for title, category, amount, offset, merchant in current:
                db.add(Expense(user_id=user.id, title=title, category=category, amount=amount, date=today.replace(day=max(1, today.day - offset)), merchant=merchant, currency='MAD'))
            for title, category, amount, day, merchant in previous:
                db.add(Expense(user_id=user.id, title=title, category=category, amount=amount, date=prior.replace(day=day), merchant=merchant, currency='MAD'))
        db.commit()


@asynccontextmanager
async def lifespan(_: FastAPI):
    if settings.auto_create_tables:
        Base.metadata.create_all(bind=engine)
    seed_demo_account()
    logger.info('SmartExpense API started')
    yield
    logger.info('SmartExpense API stopped')


app = FastAPI(
    title='SmartExpense API',
    description='Expense tracking, budgets, secure receipt extraction, and personal analytics.',
    version='1.0.0',
    docs_url='/docs',
    redoc_url='/redoc',
    lifespan=lifespan,
)
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.add_middleware(SlowAPIMiddleware)
app.add_middleware(CORSMiddleware, allow_origins=settings.cors_origin_list, allow_credentials=True, allow_methods=['GET', 'POST', 'PUT', 'PATCH', 'DELETE'], allow_headers=['Authorization', 'Content-Type'])

for route in (auth.router, expenses.router, budgets.router, ai.router):
    app.include_router(route, prefix='/api/v1')


@app.get('/health', tags=['operations'])
def health() -> dict[str, str]:
    return {'status': 'ok', 'service': 'smartexpense-api'}
