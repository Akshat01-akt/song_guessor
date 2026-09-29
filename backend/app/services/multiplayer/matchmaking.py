"""Quick-match 1v1 queue: pairs the first two different players waiting and
makes them a quick room with fixed settings."""

import asyncio
import contextlib
import json
import uuid

from app.core.redis_client import redis_client
from app.services.multiplayer import room_engine, room_hub

QUEUE_KEY = "mm:quick"
LOCK_KEY = "mm:lock"
LOCK_TTL_MS = 5000


def user_channel(user_id: str) -> str:
    return f"mm:user:{user_id}"


def _entry(user_id: str, name: str) -> str:
    return json.dumps({"user_id": user_id, "name": name}, sort_keys=True)


async def enqueue_or_match(user_id: str, name: str) -> str | None:
    """Matches the player with someone already waiting (returns the room code,
    and both players get a "matched" message) or queues them (returns None)."""
    async with _queue_lock():
        await redis_client.lrem(QUEUE_KEY, 0, _entry(user_id, name))
        while (raw := await redis_client.lpop(QUEUE_KEY)) is not None:
            other = json.loads(raw)
            if other["user_id"] == user_id:
                continue
            me = {"user_id": user_id, "name": name}
            room = await room_hub.create_room("quick", other["user_id"], 2, dict(room_engine.QUICK_SETTINGS))
            room_engine.invite(room, [(other["user_id"], other["name"]), (user_id, name)], room_hub.now_ms())
            await room_hub.save_room(room)
            await room_hub.ensure_driver(room.code)  # so an opponent who never arrives times out
            for player, opponent in ((other, me), (me, other)):
                await redis_client.publish(user_channel(player["user_id"]), json.dumps({
                    "type": "matched", "room_code": room.code,
                    "opponent": {"id": opponent["user_id"], "name": opponent["name"]},
                }))
            return room.code
        await redis_client.rpush(QUEUE_KEY, _entry(user_id, name))
        return None


async def leave_queue(user_id: str, name: str) -> None:
    await redis_client.lrem(QUEUE_KEY, 0, _entry(user_id, name))


@contextlib.asynccontextmanager
async def _queue_lock():
    token = uuid.uuid4().hex
    while not await redis_client.set(LOCK_KEY, token, nx=True, px=LOCK_TTL_MS):
        await asyncio.sleep(0.02)
    try:
        yield
    finally:
        await redis_client.eval(room_hub.RELEASE_SCRIPT, 1, LOCK_KEY, token)
