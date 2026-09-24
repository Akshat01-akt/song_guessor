from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.db.session import get_db
from app.models.user import User
from app.schemas.daily_challenge import DailyChallengePublic
from app.schemas.leaderboard import LeaderboardPublic
from app.schemas.quiz import QuizPublic
from app.services import daily_challenge_service, quiz_service

router = APIRouter()


@router.get("", response_model=DailyChallengePublic)
async def get_daily_challenge(
    current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> DailyChallengePublic:
    return await daily_challenge_service.get_status(db, current_user.id)


@router.get("/quiz", response_model=QuizPublic)
async def get_daily_quiz(
    current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> QuizPublic:
    challenge = await daily_challenge_service.get_status(db, current_user.id)
    if challenge.status != "available":
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT, detail="You've already played today's Daily Challenge"
        )
    return await quiz_service.get_quiz_public(db, challenge.quiz_id)


@router.get("/leaderboard", response_model=LeaderboardPublic)
async def get_daily_leaderboard(
    limit: int = Query(default=50, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> LeaderboardPublic:
    return await daily_challenge_service.get_leaderboard(db, current_user.id, limit)
