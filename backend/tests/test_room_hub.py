import asyncio
import json

import pytest

from app.core.redis_client import redis_client
from app.services.multiplayer import room_hub
from tests.helpers import make_user, seed_songs

pytestmark = pytest.mark.usefixtures("db_clean", "stub_catalog", "fast_timers")
SETTINGS = {"source_type": "random", "difficulty": "easy", "question_count": 5}


async def _next(pubsub, type_):
    # get_message also returns None for the (ignored) subscribe confirmation,
    # so keep polling until a real deadline
    deadline = asyncio.get_running_loop().time() + 5
    while asyncio.get_running_loop().time() < deadline:
        message = await pubsub.get_message(ignore_subscribe_messages=True, timeout=1)
        if message is None:
            continue
        envelope = json.loads(message["data"])
        if envelope["msg"]["type"] == type_:
            return envelope
    raise AssertionError(f"timed out waiting for {type_}")


async def _scenario():
    await seed_songs()
    a, _ = await make_user("ann")
    b, _ = await make_user("ben")
    room = await room_hub.create_room("private", a, 8, SETTINGS)
    assert len(room.code) == 6 and set(room.code) <= set(room_hub.CODE_ALPHABET)
    pubsub = redis_client.pubsub()
    await pubsub.subscribe(room_hub.events_channel(room.code))
    for uid, name in ((a, "ann"), (b, "ben")):
        await room_hub.push_event(room.code, {"type": "join", "user_id": uid, "name": name, "conn_id": f"c-{uid}"})
    await room_hub.ensure_driver(room.code)
    lock = await redis_client.get(room_hub.driver_key(room.code))
    await room_hub.ensure_driver(room.code)  # no-op: the lock is held
    assert await redis_client.get(room_hub.driver_key(room.code)) == lock
    snapshot = await _next(pubsub, "room_state")
    await room_hub.push_event(room.code, {"type": "client", "user_id": a, "conn_id": f"c-{a}", "msg": {"type": "start"}})
    first_round = await _next(pubsub, "round_start")
    await pubsub.aclose()
    stored = await room_hub.load_room(room.code)
    return snapshot, first_round, stored


def test_hub_runs_a_room(run):
    snapshot, first_round, stored = run(_scenario)
    assert snapshot["to"] is not None and snapshot["msg"]["stage"] == "lobby"
    assert first_round["to"] is None and first_round["msg"]["count"] == 5
    assert stored.stage in ("countdown", "playing") and stored.match_id is not None
