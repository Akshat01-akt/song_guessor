import uuid

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.rate_limit import limiter
from app.db.session import get_db
from app.models.user import User
from app.schemas.quiz import AnswerResult, AnswerSubmitRequest, QuizSessionPublic
from app.services import quiz_service

router = APIRouter()


@router.post("/{session_id}/answers", response_model=AnswerResult)
@limiter.limit("60/minute")
async def submit_answer(
    request: Request,
    session_id: uuid.UUID,
    data: AnswerSubmitRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> AnswerResult:
    try:
        return await quiz_service.submit_answer(db, current_user.id, session_id, data)
    except quiz_service.QuizForbiddenError as exc:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail=str(exc)) from exc
    except quiz_service.QuizError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc


@router.post("/{session_id}/complete", response_model=QuizSessionPublic)
@limiter.limit("30/minute")
async def complete_session(
    request: Request,
    session_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> QuizSessionPublic:
    try:
        return await quiz_service.complete_session(db, current_user.id, session_id)
    except quiz_service.QuizForbiddenError as exc:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail=str(exc)) from exc
    except quiz_service.QuizError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc
