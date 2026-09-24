import uuid
from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel


class DailyChallengePublic(BaseModel):
    challenge_date: date
    quiz_id: uuid.UUID
    question_count: int
    difficulty: str
    resets_at: datetime  # next UTC midnight
    # available: not started · in_progress: started, not finished (the one
    # attempt is used) · completed: finished
    status: Literal["available", "in_progress", "completed"]
    my_score: int | None  # completed only, streak bonus included
    my_rank: int | None
    total_players: int  # completed attempts today
    # consecutive days played — through today once completed, otherwise the
    # run that playing today would extend (0 if it's already broken)
    daily_streak: int
    # completed: the bonus included in my_score · otherwise: what playing now earns
    streak_bonus: int
