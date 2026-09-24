import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, Enum, Integer, String, func
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.models.quiz import QuizDifficulty


class QuizPack(Base):
    """A curated, themed quiz shown on the Play tab (e.g. "90s Hits"). Each
    play generates a fresh Quiz from the pack's search terms, so the songs
    vary between plays."""

    __tablename__ = "quiz_packs"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    title: Mapped[str] = mapped_column(String(64))
    # iTunes song-search terms the question pool is built from
    search_terms: Mapped[list[str]] = mapped_column(JSONB)
    difficulty: Mapped[QuizDifficulty] = mapped_column(
        Enum(QuizDifficulty, name="quiz_difficulty", create_type=False)
    )
    question_count: Mapped[int] = mapped_column(Integer, default=10)
    # presentation hints for the client card: an icon key it maps to an
    # IconData, and a "#RRGGBB" accent color
    icon: Mapped[str] = mapped_column(String(32))
    accent_color: Mapped[str] = mapped_column(String(7))
    sort_order: Mapped[int] = mapped_column(Integer, default=0)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)

    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
