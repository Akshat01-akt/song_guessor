from typing import Literal

from fastapi import APIRouter, Depends, Query, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.rate_limit import limiter
from app.db.session import get_db
from app.models.user import User
from app.schemas.leaderboard import LeaderboardPublic
from app.services import leaderboard_service

router = APIRouter()

LeaderboardMode = Literal[
    "all",
    # song sources
    "random", "artist", "genre", "playlist", "custom", "pack", "daily",
    # game modes
    "classic", "speed", "progressive", "artist_guess", "album_guess", "streak", "lives",
    # live matches (1v1 and rooms)
    "multiplayer",
]


@router.get("", response_model=LeaderboardPublic)
@limiter.limit("60/minute")
async def get_leaderboard(
    request: Request,
    period: leaderboard_service.Period = "all_time",
    mode: LeaderboardMode = "all",
    limit: int = Query(default=50, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> LeaderboardPublic:
    return await leaderboard_service.get_leaderboard(db, current_user.id, mode, period, limit)
