"""Multiplayer sockets. The first message must be {"type": "auth", "token":
<access JWT>} — browsers can't set headers on a WebSocket, and a token in
the URL would end up in access logs."""

import asyncio
import contextlib
import json
import uuid

import jwt
from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from pydantic import ValidationError

from app.core.redis_client import redis_client
from app.core.security import decode_token
from app.db.session import AsyncSessionLocal
from app.models.user import User
from app.schemas.multiplayer import AuthMessage, client_message_adapter, first_error
from app.services.multiplayer import matchmaking, room_hub

router = APIRouter()

AUTH_TIMEOUT_S = 5
CLOSE_UNAUTHORIZED = 4401
CLOSE_NOT_FOUND = 4404
# how often an open room socket checks that the room's loop is running (it
# can die with its process or on a Redis error, and timers need it)
DRIVER_CHECK_S = 2


async def authenticate(websocket: WebSocket) -> User | None:
    """Reads the auth message; closes with 4401 and returns None if it's
    missing, late or invalid."""
    try:
        raw = await asyncio.wait_for(websocket.receive_json(), AUTH_TIMEOUT_S)
    except WebSocketDisconnect:
        return None
    except (TimeoutError, ValueError):
        raw = None
    user = None
    try:
        payload = decode_token(AuthMessage.model_validate(raw).token)
        if payload.get("type") == "access":
            async with AsyncSessionLocal() as db:
                user = await db.get(User, uuid.UUID(payload["sub"]))
    except (ValidationError, jwt.PyJWTError, KeyError, ValueError):
        pass
    if user is None:
        await websocket.close(code=CLOSE_UNAUTHORIZED)
    return user


async def close_quietly(websocket: WebSocket) -> None:
    with contextlib.suppress(RuntimeError, WebSocketDisconnect):
        await websocket.close()


async def run_until_first_done(*coros) -> None:
    tasks = [asyncio.create_task(c) for c in coros]
    done, pending = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
    for task in pending:
        task.cancel()
    for task in done:
        if not task.cancelled():
            task.exception()  # retrieved on purpose: a closed socket ends the connection normally


@router.websocket("/ws/rooms/{code}")
async def room_socket(websocket: WebSocket, code: str) -> None:
    await websocket.accept()
    user = await authenticate(websocket)
    if user is None:
        return
    code = code.upper()
    if await room_hub.load_room(code) is None:
        await websocket.send_json({"type": "error", "code": "room_not_found", "message": "No room with that code"})
        await websocket.close(code=CLOSE_NOT_FOUND)
        return

    user_id, conn_id = str(user.id), uuid.uuid4().hex
    pubsub = redis_client.pubsub()
    await pubsub.subscribe(room_hub.events_channel(code))  # before joining, so the snapshot isn't missed
    try:
        await room_hub.push_event(code, {"type": "join", "user_id": user_id, "name": user.username, "conn_id": conn_id})
        await room_hub.ensure_driver(code)
        await run_until_first_done(
            _read_client(websocket, code, user_id, conn_id),
            _forward_events(websocket, pubsub, conn_id),
            _keep_driver_alive(code),
        )
    finally:
        await room_hub.push_event(code, {"type": "disconnect", "user_id": user_id, "conn_id": conn_id})
        await pubsub.aclose()
        await close_quietly(websocket)


async def _read_client(websocket: WebSocket, code: str, user_id: str, conn_id: str) -> None:
    while True:
        text = await websocket.receive_text()
        try:
            msg = client_message_adapter.validate_json(text)
        except ValidationError as exc:
            await websocket.send_json({"type": "error", "code": "invalid_message", "message": first_error(exc)})
            continue
        event = {"type": "client", "user_id": user_id, "conn_id": conn_id, "msg": msg.model_dump(mode="json")}
        await room_hub.push_event(code, event)
        await room_hub.ensure_driver(code)  # restarts the room's loop if its process died
        if msg.type == "leave":
            return


async def _keep_driver_alive(code: str) -> None:
    while True:
        await asyncio.sleep(DRIVER_CHECK_S)
        await room_hub.ensure_driver(code)


async def _forward_events(websocket: WebSocket, pubsub, conn_id: str) -> None:
    async for message in pubsub.listen():
        if message["type"] != "message":
            continue
        envelope = json.loads(message["data"])
        if envelope["to"] not in (None, conn_id):
            continue
        await websocket.send_json(envelope["msg"])
        if envelope["close"]:
            return


@router.websocket("/ws/quick-match")
async def quick_match_socket(websocket: WebSocket) -> None:
    await websocket.accept()
    user = await authenticate(websocket)
    if user is None:
        return
    user_id = str(user.id)
    pubsub = redis_client.pubsub()
    await pubsub.subscribe(matchmaking.user_channel(user_id))
    try:
        await matchmaking.enqueue_or_match(user_id, user.username)
        # after queueing, so a client that sees "queued" is really in the
        # queue; a "matched" already published waits in the pub/sub buffer
        await websocket.send_json({"type": "queued"})
        await run_until_first_done(_until_disconnect(websocket), _forward_match(websocket, pubsub))
    finally:
        await matchmaking.leave_queue(user_id, user.username)
        await pubsub.aclose()
        await close_quietly(websocket)


async def _until_disconnect(websocket: WebSocket) -> None:
    while True:
        await websocket.receive_text()  # nothing to say while queued; raises on disconnect


async def _forward_match(websocket: WebSocket, pubsub) -> None:
    async for message in pubsub.listen():
        if message["type"] == "message":
            await websocket.send_json(json.loads(message["data"]))
            return
