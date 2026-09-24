from fastapi import APIRouter, Depends, Path, Query, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.rate_limit import limiter
from app.db.session import get_db
from app.schemas.music import ArtistSearchResult, SongPublic
from app.services import music_catalog_service

router = APIRouter()


@router.get("/search", response_model=list[ArtistSearchResult])
@limiter.limit("30/minute")
async def search_artists(
    request: Request,
    q: str = Query(..., min_length=1, max_length=100),
    limit: int = Query(10, ge=1, le=50),
) -> list[dict]:
    return await music_catalog_service.search_artists(q, limit)


@router.get("/{provider_artist_id}/songs", response_model=list[SongPublic])
@limiter.limit("30/minute")
async def get_artist_songs(
    request: Request,
    provider_artist_id: str = Path(..., pattern=r"^\d+$"),
    limit: int = Query(25, ge=1, le=50),
    db: AsyncSession = Depends(get_db),
) -> list[SongPublic]:
    songs = await music_catalog_service.import_artist_songs(db, provider_artist_id, limit)
    return [SongPublic.from_song(s) for s in songs]
