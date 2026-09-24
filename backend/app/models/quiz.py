import enum
import uuid
from datetime import datetime

from sqlalchemy import DateTime, Enum, ForeignKey, Integer, String, func
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class QuizSourceType(str, enum.Enum):
    random = "random"
    artist = "artist"
    genre = "genre"
    playlist = "playlist"
    custom = "custom"
    pack = "pack"
    daily = "daily"


class GameMode(str, enum.Enum):
    """How a quiz is played, independent of where its songs come from
    (QuizSourceType) — docs/GAMEPLAY_MECHANICS.md §6."""

    classic = "classic"
    speed = "speed"
    progressive = "progressive"
    artist_guess = "artist_guess"
    album_guess = "album_guess"
    streak = "streak"
    lives = "lives"


class QuizDifficulty(str, enum.Enum):
    easy = "easy"
    medium = "medium"
    hard = "hard"
    mixed = "mixed"


class Quiz(Base):
    __tablename__ = "quizzes"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    # null for system-generated quizzes (random/daily) with no single owner
    creator_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id"), default=None
    )
    playlist_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("playlists.id"), default=None
    )
    # set for quizzes generated from a curated QuizPack (source_type "pack")
    pack_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("quiz_packs.id"), default=None
    )
    name: Mapped[str | None] = mapped_column(String(255), default=None)
    source_type: Mapped[QuizSourceType] = mapped_column(Enum(QuizSourceType, name="quiz_source_type"))
    difficulty: Mapped[QuizDifficulty] = mapped_column(Enum(QuizDifficulty, name="quiz_difficulty"))
    game_mode: Mapped[GameMode] = mapped_column(
        Enum(GameMode, name="game_mode"), default=GameMode.classic, server_default=GameMode.classic.value
    )
    question_count: Mapped[int] = mapped_column(Integer)

    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class QuizQuestion(Base):
    __tablename__ = "quiz_questions"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    quiz_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("quizzes.id"))
    position: Mapped[int] = mapped_column(Integer)
    song_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("songs.id"))
    # the 4 choices shown to the player (correct answer included), as song id strings
    option_song_ids: Mapped[list[str]] = mapped_column(JSONB)
    # resolved from difficulty at generation time — docs/GAMEPLAY_MECHANICS.md §2
    clip_start_offset_ms: Mapped[int] = mapped_column(Integer, default=0)
