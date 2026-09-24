import uuid

from pydantic import BaseModel


class QuizPackPublic(BaseModel):
    id: uuid.UUID
    title: str
    difficulty: str
    question_count: int
    icon: str
    accent_color: str
    # the requesting player's record on this pack
    times_played: int
    best_score: int | None
