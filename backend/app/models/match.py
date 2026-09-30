import enum
import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, Enum, ForeignKey, Integer, String, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class MatchKind(str, enum.Enum):
    quick = "quick"
    private = "private"


class MatchStatus(str, enum.Enum):
    in_progress = "in_progress"
    finished = "finished"
    abandoned = "abandoned"


class MatchResult(str, enum.Enum):
    win = "win"
    loss = "loss"
    draw = "draw"


class Match(Base):
    """One multiplayer game — docs/superpowers/specs/2026-09-29-multiplayer-design.md.
    The live room lives in Redis; this row is what stats and history read."""

    __tablename__ = "matches"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    room_code: Mapped[str] = mapped_column(String(6))
    kind: Mapped[MatchKind] = mapped_column(Enum(MatchKind, name="match_kind"))
    quiz_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("quizzes.id"), index=True)
    status: Mapped[MatchStatus] = mapped_column(
        Enum(MatchStatus, name="match_status"),
        default=MatchStatus.in_progress,
        server_default=MatchStatus.in_progress.value,
    )
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    finished_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), default=None)


class MatchPlayer(Base):
    __tablename__ = "match_players"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    match_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("matches.id"), index=True)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id"), index=True)
    # the player's ordinary quiz session on the match quiz
    session_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("quiz_sessions.id"), unique=True
    )
    score: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    placement: Mapped[int | None] = mapped_column(Integer, default=None)  # null until finished
    result: Mapped[MatchResult | None] = mapped_column(Enum(MatchResult, name="match_result"), default=None)
    left_early: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false")
