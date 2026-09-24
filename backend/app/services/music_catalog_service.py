"""Orchestrates the audio-source clients and persists results into our own
Artist/Song/Playlist tables (upsert by provider + provider id), so repeated
lookups don't re-hit the external APIs and quiz generation always has
internal UUIDs to work with."""

import random
import uuid

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.artist import Artist
from app.models.playlist import Playlist, PlaylistSong
from app.models.song import Song
from app.services.audio_sources import deezer_client, itunes_client


class MusicProviderError(Exception):
    """Raised when a provider lookup or import fails; the endpoint layer maps
    this to an HTTP 400."""


# Seed terms to bootstrap the "random" pool before our own songs table has
# enough variety to sample from directly.
_RANDOM_SEED_TERMS = [
    "pop hits",
    "rock classics",
    "hip hop",
    "r&b",
    "indie",
    "dance",
    "country",
    "love songs",
    "90s hits",
    "2010s hits",
]


async def _get_or_create_artist(
    db: AsyncSession,
    provider: str,
    provider_artist_id: str,
    name: str,
    image_url: str | None,
    genre: str | None,
) -> Artist:
    result = await db.execute(
        select(Artist).where(
            Artist.provider == provider, Artist.provider_artist_id == provider_artist_id
        )
    )
    artist = result.scalar_one_or_none()
    if artist is not None:
        return artist

    artist = Artist(
        provider=provider,
        provider_artist_id=provider_artist_id,
        name=name,
        image_url=image_url,
        genre=genre,
    )
    db.add(artist)
    await db.flush()
    return artist


async def _get_or_create_song(
    db: AsyncSession,
    provider: str,
    provider_track_id: str,
    title: str,
    artist: Artist | None,
    album: str | None,
    genre: str | None,
    release_year: int | None,
    artwork_url: str | None,
    preview_url: str | None,
) -> Song:
    result = await db.execute(
        select(Song).where(
            Song.provider == provider, Song.provider_track_id == provider_track_id
        )
    )
    song = result.scalar_one_or_none()
    if song is not None:
        return song

    song = Song(
        provider=provider,
        provider_track_id=provider_track_id,
        title=title,
        album=album,
        genre=genre,
        release_year=release_year,
        artwork_url=artwork_url,
        preview_url=preview_url,
    )
    song.artist = artist  # sets artist_id via the relationship, no extra SELECT needed
    db.add(song)
    await db.flush()
    return song


def _release_year(release_date: str | None) -> int | None:
    if not release_date:
        return None
    try:
        return int(release_date[:4])
    except ValueError:
        return None


async def _upsert_itunes_track(db: AsyncSession, track: dict) -> Song | None:
    preview_url = track.get("previewUrl")
    if not preview_url or not track.get("trackId"):
        return None  # unplayable — no point in cataloguing it

    artist: Artist | None = None
    if track.get("artistId"):
        artist = await _get_or_create_artist(
            db,
            provider="itunes",
            provider_artist_id=str(track["artistId"]),
            name=track.get("artistName") or "Unknown Artist",
            image_url=None,
            genre=track.get("primaryGenreName"),
        )

    return await _get_or_create_song(
        db,
        provider="itunes",
        provider_track_id=str(track["trackId"]),
        title=track.get("trackName") or "Unknown Title",
        artist=artist,
        album=track.get("collectionName"),
        genre=track.get("primaryGenreName"),
        release_year=_release_year(track.get("releaseDate")),
        artwork_url=track.get("artworkUrl100"),
        preview_url=preview_url,
    )


async def search_artists(query: str, limit: int = 10) -> list[dict]:
    results = await itunes_client.search_artists(query, limit)
    return [
        {
            "provider": "itunes",
            "provider_artist_id": str(r["artistId"]),
            "name": r["artistName"],
            "image_url": None,
            "genre": r.get("primaryGenreName"),
        }
        for r in results
        if r.get("artistId")
    ]


async def import_artist_songs(db: AsyncSession, provider_artist_id: str, limit: int = 25) -> list[Song]:
    tracks = await itunes_client.artist_top_songs(provider_artist_id, limit)
    songs = [s for t in tracks if (s := await _upsert_itunes_track(db, t)) is not None]
    await db.commit()
    return songs


async def list_genres() -> list[dict]:
    genres = await deezer_client.list_genres()
    return [{"name": g["name"], "image_url": g.get("picture_medium")} for g in genres]


async def import_genre_songs(db: AsyncSession, genre_name: str, limit: int = 25) -> list[Song]:
    tracks = await itunes_client.search_songs(genre_name, limit)
    songs = [s for t in tracks if (s := await _upsert_itunes_track(db, t)) is not None]
    await db.commit()
    return songs


async def import_random_songs(db: AsyncSession, limit: int = 25) -> list[Song]:
    result = await db.execute(select(Song).order_by(func.random()).limit(limit))
    songs = list(result.scalars().all())
    if len(songs) >= limit:
        return songs

    # Cold start: not enough cached songs yet — top up from a few seed searches.
    needed = limit - len(songs)
    seen_ids = {s.id for s in songs}
    for term in random.sample(_RANDOM_SEED_TERMS, k=min(3, len(_RANDOM_SEED_TERMS))):
        if needed <= 0:
            break
        tracks = await itunes_client.search_songs(term, needed)
        for track in tracks:
            song = await _upsert_itunes_track(db, track)
            if song is not None and song.id not in seen_ids:
                songs.append(song)
                seen_ids.add(song.id)
                needed -= 1
                if needed <= 0:
                    break
    await db.commit()
    return songs


async def get_playlist_songs(db: AsyncSession, playlist_id: uuid.UUID) -> list[Song]:
    result = await db.execute(
        select(Song)
        .join(PlaylistSong, PlaylistSong.song_id == Song.id)
        .where(PlaylistSong.playlist_id == playlist_id)
        .order_by(PlaylistSong.position)
    )
    return list(result.scalars().all())


async def import_playlist(db: AsyncSession, user_id: uuid.UUID, url: str) -> Playlist:
    try:
        playlist_id = await deezer_client.resolve_playlist_id(url)
        meta = await deezer_client.get_playlist_meta(playlist_id)
        tracks = await deezer_client.get_playlist_tracks(playlist_id)
    except ValueError as exc:
        raise MusicProviderError(str(exc)) from exc

    playlist = Playlist(
        user_id=user_id,
        provider="deezer",
        provider_playlist_id=playlist_id,
        name=meta.get("title") or "Imported playlist",
        image_url=meta.get("picture_medium"),
    )
    db.add(playlist)
    await db.flush()

    position = 0
    for track in tracks:
        preview_url = track.get("preview")
        if not preview_url or not track.get("id"):
            continue  # unplayable — skip rather than add a dead question

        deezer_artist = track.get("artist") or {}
        artist: Artist | None = None
        if deezer_artist.get("id"):
            artist = await _get_or_create_artist(
                db,
                provider="deezer",
                provider_artist_id=str(deezer_artist["id"]),
                name=deezer_artist.get("name") or "Unknown Artist",
                image_url=deezer_artist.get("picture_medium"),
                genre=None,
            )

        deezer_album = track.get("album") or {}
        song = await _get_or_create_song(
            db,
            provider="deezer",
            provider_track_id=str(track["id"]),
            title=track.get("title") or "Unknown Title",
            artist=artist,
            album=deezer_album.get("title"),
            genre=None,
            release_year=None,
            artwork_url=deezer_album.get("cover_medium"),
            preview_url=preview_url,
        )
        db.add(PlaylistSong(playlist_id=playlist.id, song_id=song.id, position=position))
        position += 1

    await db.commit()
    await db.refresh(playlist)
    return playlist
