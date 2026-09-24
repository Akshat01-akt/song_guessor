from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.db.session import get_db
from app.models.user import User
from app.schemas.user import QuizHistoryItem, UserPublic, UserStats
from app.services import stats_service

router = APIRouter()


@router.get("/me", response_model=UserPublic)
async def read_current_user(current_user: User = Depends(get_current_user)) -> User:
    return current_user


@router.get("/me/stats", response_model=UserStats)
async def read_my_stats(
    current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> UserStats:
    return await stats_service.get_user_stats(db, current_user.id)


@router.get("/me/history", response_model=list[QuizHistoryItem])
async def read_my_history(
    limit: int = Query(default=20, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> list[QuizHistoryItem]:
    return await stats_service.get_quiz_history(db, current_user.id, limit)
