from fastapi import APIRouter, Depends, Path, Query, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.rate_limit import limiter
from app.db.session import get_db
from app.schemas.music import GenrePublic, SongPublic
from app.services import music_catalog_service

router = APIRouter()


@router.get("", response_model=list[GenrePublic])
@limiter.limit("30/minute")
async def list_genres(request: Request) -> list[dict]:
    return await music_catalog_service.list_genres()


@router.get("/{genre_name}/songs", response_model=list[SongPublic])
@limiter.limit("30/minute")
async def get_genre_songs(
    request: Request,
    genre_name: str = Path(..., min_length=1, max_length=50),
    limit: int = Query(25, ge=1, le=50),
    db: AsyncSession = Depends(get_db),
) -> list[SongPublic]:
    songs = await music_catalog_service.import_genre_songs(db, genre_name, limit)
    return [SongPublic.from_song(s) for s in songs]
