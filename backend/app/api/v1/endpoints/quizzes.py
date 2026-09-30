import uuid

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.rate_limit import limiter
from app.db.session import get_db
from app.models.user import User
from app.schemas.quiz import QuizCreateRequest, QuizPublic, QuizSessionPublic
from app.services import quiz_service
from app.services.multiplayer import match_store

router = APIRouter()


@router.post("", response_model=QuizPublic, status_code=status.HTTP_201_CREATED)
@limiter.limit("20/minute")
async def create_quiz(
    request: Request,
    data: QuizCreateRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> QuizPublic:
    try:
        quiz = await quiz_service.generate_quiz(db, current_user.id, data)
    except quiz_service.QuizError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc
    return await quiz_service.get_quiz_public(db, quiz.id)


@router.get("/{quiz_id}", response_model=QuizPublic)
async def get_quiz(quiz_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> QuizPublic:
    if await match_store.is_match_quiz(db, quiz_id):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Quiz not found")
    quiz = await quiz_service.get_quiz_public(db, quiz_id)
    if quiz is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Quiz not found")
    return quiz


@router.post(
    "/{quiz_id}/sessions", response_model=QuizSessionPublic, status_code=status.HTTP_201_CREATED
)
@limiter.limit("30/minute")
async def start_quiz_session(
    request: Request,
    quiz_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> QuizSessionPublic:
    if await match_store.is_match_quiz(db, quiz_id):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Quiz not found")
    try:
        return await quiz_service.start_session(db, current_user.id, quiz_id)
    except quiz_service.QuizConflictError as exc:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=str(exc)) from exc
    except quiz_service.QuizError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc
