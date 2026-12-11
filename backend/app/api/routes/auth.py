from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session
from app.api.deps import current_user
from app.core.database import get_db
from app.core.limiter import limiter
from app.core.security import create_access_token, create_refresh_token, decode_token, hash_password, verify_password
from app.models import RefreshToken, User
from app.schemas import TokenOut, TokenRefresh, UserCreate, UserLogin, UserOut

router = APIRouter(prefix='/auth', tags=['authentication'])


def _issue_tokens(db: Session, user: User) -> TokenOut:
    refresh, jti, expires = create_refresh_token(user.id)
    db.add(RefreshToken(jti=jti, user_id=user.id, expires_at=expires))
    db.commit()
    return TokenOut(access_token=create_access_token(user.id), refresh_token=refresh, user=UserOut.model_validate(user))


@router.post('/register', response_model=TokenOut, status_code=status.HTTP_201_CREATED)
@limiter.limit('5/minute')
def register(payload: UserCreate, request: Request, db: Session = Depends(get_db)) -> TokenOut:
    normalized_email = str(payload.email).strip().lower()
    if db.scalar(select(User.id).where(User.email == normalized_email)):
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail='An account with this email already exists')
    user = User(name=payload.name, email=normalized_email, password_hash=hash_password(payload.password))
    db.add(user)
    try:
        db.flush()
        return _issue_tokens(db, user)
    except IntegrityError as error:
        db.rollback()
        raise HTTPException(status_code=409, detail='An account with this email already exists') from error


@router.post('/login', response_model=TokenOut)
@limiter.limit('10/minute')
def login(payload: UserLogin, request: Request, db: Session = Depends(get_db)) -> TokenOut:
    email = str(payload.email).strip().lower()
    user = db.scalar(select(User).where(User.email == email))
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail='Email or password is incorrect')
    return _issue_tokens(db, user)


@router.post('/refresh', response_model=TokenOut)
@limiter.limit('20/minute')
def refresh(payload: TokenRefresh, request: Request, db: Session = Depends(get_db)) -> TokenOut:
    claims = decode_token(payload.refresh_token)
    if not claims or claims.get('typ') != 'refresh' or not claims.get('jti'):
        raise HTTPException(status_code=401, detail='Invalid or expired refresh token')
    record = db.get(RefreshToken, claims['jti'])
    now = datetime.now(timezone.utc)
    expires = record.expires_at.replace(tzinfo=timezone.utc) if record and record.expires_at.tzinfo is None else record.expires_at if record else now
    if record is None or record.revoked or expires <= now or record.user_id != claims.get('sub'):
        raise HTTPException(status_code=401, detail='Refresh token has expired or was already used')
    user = db.get(User, record.user_id)
    if user is None:
        raise HTTPException(status_code=401, detail='Account no longer exists')
    record.revoked = True
    return _issue_tokens(db, user)


@router.post('/logout', status_code=status.HTTP_204_NO_CONTENT)
def logout(payload: TokenRefresh, user: User = Depends(current_user), db: Session = Depends(get_db)) -> None:
    claims = decode_token(payload.refresh_token)
    if claims and claims.get('typ') == 'refresh' and claims.get('sub') == user.id and claims.get('jti'):
        record = db.get(RefreshToken, claims['jti'])
        if record and record.user_id == user.id:
            record.revoked = True
            db.commit()


@router.get('/me', response_model=UserOut)
def me(user: User = Depends(current_user)) -> UserOut:
    return UserOut.model_validate(user)


@router.delete('/me', status_code=status.HTTP_204_NO_CONTENT)
def delete_me(user: User = Depends(current_user), db: Session = Depends(get_db)) -> None:
    db.delete(user)
    db.commit()
