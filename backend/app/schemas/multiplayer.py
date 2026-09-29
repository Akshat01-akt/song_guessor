import uuid
from typing import Annotated, Literal, Union

from pydantic import BaseModel, Field, TypeAdapter, ValidationError, model_validator

from app.schemas.quiz import GenreName, ProviderArtistId, QuizDifficultyLiteral


class RoomSettings(BaseModel):
    """What a private room plays. Always Classic rules."""

    source_type: Literal["random", "artist", "genre", "playlist", "pack"]
    difficulty: QuizDifficultyLiteral = "mixed"
    question_count: int = Field(default=10, ge=5, le=20)  # packs use their own count
    provider_artist_ids: list[ProviderArtistId] = Field(default_factory=list, max_length=5)
    genre_names: list[GenreName] = Field(default_factory=list, max_length=5)
    playlist_ids: list[uuid.UUID] = Field(default_factory=list, max_length=5)
    pack_id: uuid.UUID | None = None

    @model_validator(mode="after")
    def _source_has_its_ids(self) -> "RoomSettings":
        needs = {
            "artist": ("provider_artist_ids", self.provider_artist_ids),
            "genre": ("genre_names", self.genre_names),
            "playlist": ("playlist_ids", self.playlist_ids),
            "pack": ("pack_id", self.pack_id),
        }
        if self.source_type in needs and not needs[self.source_type][1]:
            raise ValueError(f"a {self.source_type} room needs {needs[self.source_type][0]}")
        return self


class CreateRoomRequest(BaseModel):
    settings: RoomSettings
    max_players: int = Field(default=8, ge=2, le=8)


class CreateRoomResponse(BaseModel):
    code: str


class RoomPreview(BaseModel):
    exists: bool
    kind: str | None = None
    player_count: int = 0
    max_players: int | None = None
    settings: dict | None = None
    stage: str | None = None
    joinable: bool = False


class AuthMessage(BaseModel):
    type: Literal["auth"]
    token: str


class UpdateSettingsMessage(BaseModel):
    type: Literal["update_settings"]
    settings: RoomSettings


class StartMessage(BaseModel):
    type: Literal["start"]


class AnswerMessage(BaseModel):
    type: Literal["answer"]
    question_id: uuid.UUID
    selected_song_id: uuid.UUID | None = None
    response_time_ms: int | None = Field(default=None, ge=0, le=120_000)


class PlayAgainMessage(BaseModel):
    type: Literal["play_again"]


class LeaveMessage(BaseModel):
    type: Literal["leave"]


ClientMessage = Annotated[
    Union[UpdateSettingsMessage, StartMessage, AnswerMessage, PlayAgainMessage, LeaveMessage],
    Field(discriminator="type"),
]
client_message_adapter: TypeAdapter[ClientMessage] = TypeAdapter(ClientMessage)


def first_error(exc: ValidationError) -> str:
    err = exc.errors()[0]
    where = ".".join(str(part) for part in err["loc"])
    return f"{where}: {err['msg']}" if where else err["msg"]
