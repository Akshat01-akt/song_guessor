"""Runs rooms: state in Redis, one driver loop per room, events out over
pub/sub, DB effects via match_store.

Sockets never change room state. They push events onto the room's inbox
list; the driver — whichever process holds room:{code}:driver — pops them
one at a time, applies them with room_engine and saves the result, so each
room has exactly one writer. Timers fire when the driver's wait for the
next event runs out."""

import asyncio
import json
import logging
import secrets
import time
import uuid

from sqlalchemy import select

from app.core.redis_client import redis_client
from app.db.session import AsyncSessionLocal
from app.models.match import Match, MatchStatus
from app.schemas.quiz import AnswerSubmitRequest
from app.services import quiz_service
from app.services.multiplayer import match_store, room_engine
from app.services.multiplayer.room_engine import (
    AbandonMatch, DeleteRoom, FinishMatch, GenerateMatch, Out, Room, SubmitAnswer,
)

log = logging.getLogger(__name__)

CODE_ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"  # no 0/O, 1/I/L
CODE_LENGTH = 6
STATE_TTL_S = 30 * 60
LOCK_TTL_MS = 10_000
LOCK_RENEW_S = 3
MAX_WAIT_MS = 1000

_RENEW_SCRIPT = (
    "if redis.call('get', KEYS[1]) == ARGV[1] then "
    "return redis.call('pexpire', KEYS[1], ARGV[2]) else return 0 end"
)
RELEASE_SCRIPT = (
    "if redis.call('get', KEYS[1]) == ARGV[1] then return redis.call('del', KEYS[1]) else return 0 end"
)

# strong references, so running loops aren't garbage-collected
_drivers: set[asyncio.Task] = set()
_background: set[asyncio.Task] = set()


def now_ms() -> int:
    return int(time.time() * 1000)


def state_key(code: str) -> str:
    return f"room:{code}"


def inbox_key(code: str) -> str:
    return f"room:{code}:inbox"


def events_channel(code: str) -> str:
    return f"room:{code}:events"


def driver_key(code: str) -> str:
    return f"room:{code}:driver"


async def load_room(code: str) -> Room | None:
    raw = await redis_client.get(state_key(code))
    return Room.from_dict(json.loads(raw)) if raw else None


async def save_room(room: Room) -> None:
    await redis_client.set(state_key(room.code), json.dumps(room.to_dict()), ex=STATE_TTL_S)


async def create_room(kind: str, host_id: str, max_players: int, settings: dict) -> Room:
    for _ in range(20):
        code = "".join(secrets.choice(CODE_ALPHABET) for _ in range(CODE_LENGTH))
        room = Room(code=code, kind=kind, host_id=host_id, max_players=max_players, settings=settings)
        if await redis_client.set(state_key(code), json.dumps(room.to_dict()), ex=STATE_TTL_S, nx=True):
            return room
    raise RuntimeError("Could not allocate a room code")


async def abandon_orphaned_matches() -> int:
    """Marks in-progress matches whose room is gone (the process running it
    died and the room's state expired) as abandoned. Run at startup."""
    async with AsyncSessionLocal() as db:
        matches = (await db.execute(select(Match).where(Match.status == MatchStatus.in_progress))).scalars().all()
        orphans = []
        for match in matches:
            room = await load_room(match.room_code)
            if room is None or room.match_id != str(match.id):
                orphans.append(str(match.id))
    for match_id in orphans:
        async with AsyncSessionLocal() as db:
            await match_store.abandon_match(db, match_id)
    return len(orphans)


async def push_event(code: str, event: dict) -> None:
    pipe = redis_client.pipeline()
    pipe.rpush(inbox_key(code), json.dumps(event))
    pipe.expire(inbox_key(code), STATE_TTL_S)
    await pipe.execute()


async def ensure_driver(code: str) -> None:
    token = uuid.uuid4().hex
    if await redis_client.set(driver_key(code), token, nx=True, px=LOCK_TTL_MS):
        _keep(_drivers, asyncio.create_task(_drive(code, token)))


def _keep(tasks: set[asyncio.Task], task: asyncio.Task) -> None:
    tasks.add(task)
    task.add_done_callback(tasks.discard)


async def _drive(code: str, token: str) -> None:
    heartbeat = asyncio.create_task(_heartbeat(code, token, asyncio.current_task()))
    try:
        while True:
            room = await load_room(code)
            if room is None:
                return
            deadline = room_engine.next_deadline(room)
            wait_ms = MAX_WAIT_MS if deadline is None else min(MAX_WAIT_MS, deadline - now_ms())
            if wait_ms > 0:
                item = await redis_client.blpop([inbox_key(code)], timeout=wait_ms / 1000)
                raw = item[1] if item else None
            else:
                raw = await redis_client.lpop(inbox_key(code))
            event = json.loads(raw) if raw else {"type": "tick"}
            if not await _step(room, event):
                return
    except asyncio.CancelledError:
        pass  # lost the lock
    except Exception:
        log.exception("Room %s driver crashed", code)
    finally:
        heartbeat.cancel()
        await redis_client.eval(RELEASE_SCRIPT, 1, driver_key(code), token)


async def _heartbeat(code: str, token: str, driver: asyncio.Task) -> None:
    while True:
        await asyncio.sleep(LOCK_RENEW_S)
        if not await redis_client.eval(_RENEW_SCRIPT, 1, driver_key(code), token, LOCK_TTL_MS):
            driver.cancel()
            return


async def _step(room: Room, event: dict) -> bool:
    """Applies [event] and every result it triggers. DB effects run before
    the messages go out, so a client that sees game_over can already read
    its updated stats. Returns False once the room is gone."""
    pending = [event]
    while pending:
        outs, effects = room_engine.apply(room, pending.pop(0), now_ms())
        closing = any(isinstance(e, DeleteRoom) for e in effects)
        if not closing:
            await save_room(room)
        for effect in effects:
            follow_up = await _perform(room, effect)
            if follow_up is not None:
                pending.append(follow_up)
        await _publish(room.code, outs)
        if closing:
            await redis_client.delete(state_key(room.code), inbox_key(room.code))
            return False
    return True


async def _publish(code: str, outs: list[Out]) -> None:
    if not outs:
        return
    pipe = redis_client.pipeline()
    for out in outs:
        pipe.publish(events_channel(code), json.dumps({"to": out.to, "close": out.close, "msg": out.msg}))
    await pipe.execute()


async def _perform(room: Room, effect) -> dict | None:
    """Runs one effect; returns the result event to apply next, if any."""
    if isinstance(effect, GenerateMatch):
        # can take seconds (music provider calls): run beside the loop and
        # report back through the inbox
        _keep(_background, asyncio.create_task(_generate(room.code, effect)))
        return None
    try:
        async with AsyncSessionLocal() as db:
            if isinstance(effect, SubmitAnswer):
                result = await quiz_service.submit_answer(
                    db, uuid.UUID(effect.user_id), uuid.UUID(effect.session_id),
                    AnswerSubmitRequest(
                        question_id=effect.question_id,
                        selected_song_id=effect.selected_song_id,
                        response_time_ms=effect.response_time_ms,
                    ),
                )
                return {
                    "type": "answer_scored", "user_id": effect.user_id, "question_id": effect.question_id,
                    "is_correct": result.is_correct, "tier": result.tier, "points": result.points_awarded,
                    "total": result.session_score, "streak": result.current_streak,
                }
            if isinstance(effect, FinishMatch):
                await match_store.finish_match(db, effect.match_id, effect.results)
            elif isinstance(effect, AbandonMatch):
                await match_store.abandon_match(db, effect.match_id)
    except Exception:
        log.exception("Room %s: effect %s failed", room.code, type(effect).__name__)
    return None


async def _generate(code: str, effect: GenerateMatch) -> None:
    try:
        async with AsyncSessionLocal() as db:
            match_id, questions, sessions = await match_store.generate_match(
                db, code, effect.kind, effect.host_id, effect.settings, effect.user_ids
            )
        event = {"type": "quiz_ready", "match_id": match_id, "questions": questions, "sessions": sessions}
    except quiz_service.QuizError as exc:
        event = {"type": "quiz_failed", "message": str(exc)}
    except Exception:
        log.exception("Room %s: quiz generation failed", code)
        event = {"type": "quiz_failed", "message": "Couldn't start the game — try again"}
    await push_event(code, event)
    await ensure_driver(code)  # the loop may have died while this ran
