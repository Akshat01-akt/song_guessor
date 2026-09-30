import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict, EmailStr, Field

from app.schemas.leaderboard import TierInfo


class UserCreate(BaseModel):
    username: str = Field(min_length=3, max_length=32)
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)


class UserPublic(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    username: str
    email: EmailStr
    avatar_url: str | None
    created_at: datetime


class ModeStats(BaseModel):
    game_mode: str
    games_played: int
    total_score: int
    best_score: int
    accuracy: float  # 0.0-1.0


class MultiplayerStats(BaseModel):
    games: int
    wins: int
    losses: int
    draws: int
    win_rate: float  # 0.0-1.0


class MatchTag(BaseModel):
    placement: int | None
    player_count: int


class UserStats(BaseModel):
    games_played: int
    total_score: int
    correct_answers: int
    wrong_answers: int
    accuracy: float  # 0.0-1.0
    best_streak: int
    day_streak: int  # consecutive days (ending today or yesterday) with a completed quiz
    global_rank: int | None  # all-time, all modes; null until the first completed quiz
    weekly_points: int
    tier: TierInfo
    modes: list[ModeStats]  # only modes the player has completed a quiz in, most-played first
    multiplayer: MultiplayerStats


class QuizHistoryItem(BaseModel):
    session_id: uuid.UUID
    quiz_name: str | None
    source_type: str
    game_mode: str
    difficulty: str
    score: int
    correct_answers: int
    wrong_answers: int
    best_streak: int
    completed_at: datetime
    match: MatchTag | None = None  # set for multiplayer games
