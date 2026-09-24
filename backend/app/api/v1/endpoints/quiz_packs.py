import uuid

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.rate_limit import limiter
from app.db.session import get_db
from app.models.user import User
from app.schemas.quiz import QuizPublic
from app.schemas.quiz_pack import QuizPackPublic
from app.services import quiz_pack_service, quiz_service

router = APIRouter()


@router.get("", response_model=list[QuizPackPublic])
async def list_quiz_packs(
    current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> list[QuizPackPublic]:
    return await quiz_pack_service.list_packs(db, current_user.id)


@router.post("/{pack_id}/quizzes", response_model=QuizPublic, status_code=status.HTTP_201_CREATED)
@limiter.limit("20/minute")
async def create_pack_quiz(
    request: Request,
    pack_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> QuizPublic:
    try:
        quiz = await quiz_pack_service.generate_pack_quiz(db, current_user.id, pack_id)
    except quiz_service.QuizError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc
    return await quiz_service.get_quiz_public(db, quiz.id)
