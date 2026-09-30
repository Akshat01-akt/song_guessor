from fastapi import APIRouter, Depends, Request, status

from app.api.deps import get_current_user
from app.core.rate_limit import limiter
from app.models.user import User
from app.schemas.multiplayer import CreateRoomRequest, CreateRoomResponse, RoomPreview
from app.services.multiplayer import room_hub

router = APIRouter()


@router.post("", response_model=CreateRoomResponse, status_code=status.HTTP_201_CREATED)
@limiter.limit("10/minute")
async def create_room(
    request: Request, data: CreateRoomRequest, current_user: User = Depends(get_current_user)
) -> CreateRoomResponse:
    room = await room_hub.create_room(
        "private", str(current_user.id), data.max_players, data.settings.model_dump(mode="json")
    )
    return CreateRoomResponse(code=room.code)


@router.get("/{code}", response_model=RoomPreview)
async def preview_room(code: str, current_user: User = Depends(get_current_user)) -> RoomPreview:
    room = await room_hub.load_room(code.upper())
    if room is None:
        return RoomPreview(exists=False)
    return RoomPreview(
        exists=True,
        kind=room.kind,
        player_count=len(room.players),
        max_players=room.max_players,
        settings=room.settings,
        stage=room.stage,
        joinable=room.kind == "private" and room.stage == "lobby" and len(room.players) < room.max_players,
    )
