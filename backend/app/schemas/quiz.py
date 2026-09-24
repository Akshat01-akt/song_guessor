import uuid
from datetime import datetime
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field

QuizSourceType = Literal["random", "artist", "genre", "playlist", "custom"]
QuizDifficultyLiteral = Literal["easy", "medium", "hard", "mixed"]
GameModeLiteral = Literal[
    "classic", "speed", "progressive", "artist_guess", "album_guess", "streak", "lives"
]

ProviderArtistId = Annotated[str, Field(pattern=r"^\d+$")]
GenreName = Annotated[str, Field(min_length=1, max_length=50)]


class QuizCreateRequest(BaseModel):
    source_type: QuizSourceType
    difficulty: QuizDifficultyLiteral
    game_mode: GameModeLiteral = "classic"
    # ignored for streak/lives, which always get ENDLESS_QUESTION_COUNT
    question_count: int = Field(default=10, ge=1, le=30)
    name: str | None = Field(default=None, max_length=255)
    # populated depending on source_type / the custom builder's selections —
    # see docs/GAMEPLAY_MECHANICS.md §3-4. Bounded so a request can't force us
    # into dozens of provider calls or a huge exclusion-list query.
    provider_artist_ids: list[ProviderArtistId] = Field(default_factory=list, max_length=5)
    genre_names: list[GenreName] = Field(default_factory=list, max_length=5)
    playlist_ids: list[uuid.UUID] = Field(default_factory=list, max_length=5)
    excluded_song_ids: list[uuid.UUID] = Field(default_factory=list, max_length=200)


class QuizOptionPublic(BaseModel):
    """A guessable choice — deliberately lean (no preview_url): only the
    correct song's clip is ever played, so giving every option its own
    playable audio URL would let the clip be identified by comparing URLs
    instead of by listening."""

    id: uuid.UUID
    title: str
    artist_name: str | None
    album: str | None
    artwork_url: str | None


class QuizQuestionPublic(BaseModel):
    id: uuid.UUID
    position: int
    clip_preview_url: str
    clip_start_offset_ms: int
    # correct answer is intentionally not marked — it's a buzz-in mechanic,
    # revealed only via the answer submission response
    options: list[QuizOptionPublic]


class QuizPublic(BaseModel):
    id: uuid.UUID
    name: str | None
    source_type: str
    difficulty: str
    game_mode: str
    question_count: int
    questions: list[QuizQuestionPublic]


class AnswerSubmitRequest(BaseModel):
    question_id: uuid.UUID
    selected_song_id: uuid.UUID | None = None
    # generous upper bound — anything past the 15s clip already scores 0 via
    # tier_for_response_time, this just rejects garbage input
    response_time_ms: int | None = Field(default=None, ge=0, le=120_000)


class AnswerResult(BaseModel):
    is_correct: bool
    correct_song_id: uuid.UUID
    tier: int | None
    points_awarded: int
    current_streak: int
    session_score: int
    # streak/lives only: the player is out — no further answers are accepted
    game_over: bool = False


class QuizSessionPublic(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    quiz_id: uuid.UUID
    score: int
    correct_answers: int
    wrong_answers: int
    best_streak: int
    started_at: datetime
    completed_at: datetime | None
