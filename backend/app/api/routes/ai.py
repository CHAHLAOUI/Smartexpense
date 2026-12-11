from fastapi import APIRouter, Depends, File, HTTPException, Request, UploadFile, status
from sqlalchemy.orm import Session
from app.api.deps import current_user
from app.core.config import settings
from app.core.database import get_db
from app.core.limiter import limiter
from app.models import User
from app.schemas import AssistantMessage, AssistantReply, ReceiptResult
from app.services.ai_service import answer_expense_question, extract_receipt

router = APIRouter(tags=['AI assistant and receipts'])
_IMAGE_TYPES = {
    'image/jpeg': (b'\xff\xd8\xff',),
    'image/png': (b'\x89PNG\r\n\x1a\n',),
    'image/webp': (b'RIFF',),
}


@router.post('/receipts/scan', response_model=ReceiptResult)
@limiter.limit('8/minute')
async def scan_receipt(request: Request, image: UploadFile = File(...), user: User = Depends(current_user)) -> ReceiptResult:
    del user
    if image.content_type not in _IMAGE_TYPES:
        raise HTTPException(status_code=415, detail='Upload a JPEG, PNG, or WebP receipt image')
    data = await image.read(settings.max_receipt_bytes + 1)
    if len(data) > settings.max_receipt_bytes:
        raise HTTPException(status_code=413, detail='Receipt image exceeds the 8 MB limit')
    signatures = _IMAGE_TYPES[image.content_type]
    if not any(data.startswith(signature) for signature in signatures):
        raise HTTPException(status_code=415, detail='File content does not match an accepted image type')
    if image.content_type == 'image/webp' and data[8:12] != b'WEBP':
        raise HTTPException(status_code=415, detail='Invalid WebP image')
    try:
        return await extract_receipt(data, image.content_type)
    except Exception as error:
        raise HTTPException(status_code=502, detail='Receipt extraction is temporarily unavailable') from error


@router.post('/assistant/chat', response_model=AssistantReply)
@limiter.limit('30/minute')
async def assistant_chat(request: Request, payload: AssistantMessage, user: User = Depends(current_user), db: Session = Depends(get_db)) -> AssistantReply:
    reply, provider = await answer_expense_question(db, user, payload.message.strip())
    return AssistantReply(reply=reply, provider=provider)
