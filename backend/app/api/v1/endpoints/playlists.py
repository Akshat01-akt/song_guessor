from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.rate_limit import limiter
from app.db.session import get_db
from app.models.user import User
from app.schemas.music import PlaylistImportRequest, PlaylistPublic, SongPublic
from app.services import music_catalog_service

router = APIRouter()


@router.post("/import", response_model=PlaylistPublic, status_code=status.HTTP_201_CREATED)
@limiter.limit("10/minute")
async def import_playlist(
    request: Request,
    data: PlaylistImportRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> PlaylistPublic:
    try:
        playlist = await music_catalog_service.import_playlist(db, current_user.id, data.url)
    except music_catalog_service.MusicProviderError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    songs = await music_catalog_service.get_playlist_songs(db, playlist.id)
    return PlaylistPublic(
        id=playlist.id,
        name=playlist.name,
        image_url=playlist.image_url,
        songs=[SongPublic.from_song(s) for s in songs],
    )
