import uuid
from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, Integer, String, UniqueConstraint, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base
from app.models.artist import Artist


class Song(Base):
    __tablename__ = "songs"
    __table_args__ = (
        UniqueConstraint("provider", "provider_track_id", name="uq_song_provider_track"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    # audio source this preview_url/artwork came from — see
    # app/services/audio_sources/ (iTunes for artist/genre/random, Deezer for
    # playlist import only — Deezer's track search/chart/top endpoints return
    # empty results from some regions, iTunes has no playlist API)
    provider: Mapped[str] = mapped_column(String(32))
    provider_track_id: Mapped[str] = mapped_column(String(64))

    title: Mapped[str] = mapped_column(String(255), index=True)
    artist_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("artists.id"), default=None
    )
    # lazy="joined": every Song fetch also wants the artist name, so eager-load
    # by default rather than repeating an explicit join at every call site.
    artist: Mapped[Artist | None] = relationship(lazy="joined")
    album: Mapped[str | None] = mapped_column(String(255), default=None)
    genre: Mapped[str | None] = mapped_column(String(64), index=True, default=None)
    release_year: Mapped[int | None] = mapped_column(Integer, default=None)
    artwork_url: Mapped[str | None] = mapped_column(String(512), default=None)
    preview_url: Mapped[str | None] = mapped_column(String(512), default=None)

    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
