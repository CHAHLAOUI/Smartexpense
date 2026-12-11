from datetime import date as Date, datetime
from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator


class UserCreate(BaseModel):
    name: str = Field(min_length=2, max_length=120)
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)

    @field_validator('name')
    @classmethod
    def trim_name(cls, value: str) -> str:
        value = value.strip()
        if len(value) < 2:
            raise ValueError('Name must contain at least two characters')
        return value


class UserLogin(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=128)


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    name: str
    email: EmailStr
    currency: str
    created_at: datetime


class TokenRefresh(BaseModel):
    refresh_token: str


class TokenOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = 'bearer'
    user: UserOut


class ExpenseCreate(BaseModel):
    title: str = Field(min_length=1, max_length=180)
    merchant: str = Field(default='', max_length=180)
    category: str = Field(min_length=1, max_length=60)
    amount: float = Field(gt=0, le=1_000_000_000)
    date: Date = Field(default_factory=Date.today)
    note: str = Field(default='', max_length=500)
    currency: str = Field(default='MAD', min_length=3, max_length=3)
    receipt_items: list[dict] = Field(default_factory=list, max_length=100)


class ExpenseUpdate(BaseModel):
    title: str | None = Field(default=None, min_length=1, max_length=180)
    merchant: str | None = Field(default=None, max_length=180)
    category: str | None = Field(default=None, min_length=1, max_length=60)
    amount: float | None = Field(default=None, gt=0, le=1_000_000_000)
    date: Date | None = None
    note: str | None = Field(default=None, max_length=500)
    currency: str | None = Field(default=None, min_length=3, max_length=3)
    receipt_items: list[dict] | None = Field(default=None, max_length=100)


class ExpenseOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    title: str
    merchant: str
    category: str
    amount: float
    currency: str
    date: Date
    note: str
    receipt_items: list[dict]
    created_at: datetime
    updated_at: datetime


class ExpensePage(BaseModel):
    items: list[ExpenseOut]
    total: int


class BudgetCreate(BaseModel):
    category: str = Field(min_length=1, max_length=60)
    amount: float = Field(gt=0, le=1_000_000_000)
    period: Date
    currency: str = Field(default='MAD', min_length=3, max_length=3)


class BudgetOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    category: str
    amount: float
    period: Date
    currency: str


class AssistantMessage(BaseModel):
    message: str = Field(min_length=1, max_length=2000)


class AssistantReply(BaseModel):
    reply: str
    provider: str


class ReceiptItem(BaseModel):
    name: str
    quantity: float | None = None
    unit_price: float | None = None
    total: float | None = None


class ReceiptResult(BaseModel):
    merchant: str | None = None
    date: Date | None = None
    products: list[ReceiptItem] = Field(default_factory=list)
    taxes: float | None = None
    total: float | None = None
    currency: str = 'MAD'
    suggested_category: str = 'Other'
    provider: str
