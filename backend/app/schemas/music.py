import uuid

from pydantic import BaseModel, Field

from app.models.song import Song


class ArtistSearchResult(BaseModel):
    provider: str
    provider_artist_id: str
    name: str
    image_url: str | None
    genre: str | None = None


class GenrePublic(BaseModel):
    name: str
    image_url: str | None


class SongPublic(BaseModel):
    id: uuid.UUID
    title: str
    artist_name: str | None
    album: str | None
    genre: str | None
    artwork_url: str | None
    preview_url: str | None

    @classmethod
    def from_song(cls, song: Song) -> "SongPublic":
        return cls(
            id=song.id,
            title=song.title,
            artist_name=song.artist.name if song.artist else None,
            album=song.album,
            genre=song.genre,
            artwork_url=song.artwork_url,
            preview_url=song.preview_url,
        )


class PlaylistImportRequest(BaseModel):
    url: str = Field(min_length=1, max_length=2048)


class PlaylistPublic(BaseModel):
    id: uuid.UUID
    name: str
    image_url: str | None
    songs: list[SongPublic]
