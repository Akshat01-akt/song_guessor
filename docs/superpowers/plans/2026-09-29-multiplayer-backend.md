# Multiplayer Backend Implementation Plan (plan 1 of 3)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A FastAPI backend that runs live 1v1 (quick match or code) and multi-player rooms over WebSockets, scores them with the existing solo scoring, and records results in stats and leaderboards.

**Architecture:** `room_engine.py` is a pure state machine (state + event + time → new state, outbound messages, effects). `room_hub.py` wraps it: room state in Redis, one "driver" loop per room that consumes a Redis inbox list and timers, pub/sub fan-out to sockets, and DB effects via `match_store.py`. Sockets never mutate state; they push events to the inbox, so each room has exactly one writer.

**Tech Stack:** FastAPI 0.121 WebSockets, redis-py 5.2 asyncio (lists, pub/sub, Lua), SQLAlchemy 2 async + Alembic, pytest 8 + Starlette `TestClient`.

**Spec:** `docs/superpowers/specs/2026-09-29-multiplayer-design.md`

Plans 2 (website) and 3 (app) are written after this plan ships, against the final protocol.

## Global Constraints

- Room code: 6 chars from `ABCDEFGHJKMNPQRSTUVWXYZ23456789`; URLs accept any case (normalised to upper).
- Private room 2–8 players (`max_players` default 8), start needs ≥ 2; quick match exactly 2, fixed settings `random / mixed / 10 / classic`.
- Room settings: source `random|artist|genre|playlist|pack`, difficulty `easy|medium|hard|mixed`, `question_count` 5–20; always Classic.
- Timers: countdown 3000 ms, answer window 15000 ms, grace 1500 ms, reveal 4000 ms, reconnect grace 30000 ms, room state TTL 30 min, driver lock TTL 10 s renewed every 3 s.
- Response time used for scoring: `max(client_rt, server_elapsed − 1500)`, `server_elapsed` when the client sends none; never below 0.
- WebSocket auth: first message `{"type":"auth","token":...}` within 5 s, else close 4401.
- All scoring goes through `quiz_service.submit_answer` / `complete_session`; match sessions add leaderboard mode `"multiplayer"`.
- REST `/quiz-sessions/{id}/answers|complete` → 403 for match sessions; `GET /quizzes/{id}` and `POST /quizzes/{id}/sessions` → 404 for match quizzes.
- `POST /rooms` rate limit 10/minute.
- Tests run inside the backend container: `cd backend && docker compose exec backend pytest` (separate DB `songguessor_test`, Redis db 15).
- After the backend is done: update `docs/API_REFERENCE.md`, `docs/GAMEPLAY_MECHANICS.md`, `docs/MOBILE_STATUS.md`, `docs/WEBSITE_STATUS.md`, `COMMANDS.md`.

## Review Focus

1. **Last answer of a round** — the round must close only after that answer is scored, so `round_result` shows its points (not 0). Test: `test_last_answer_closes_round_with_its_points` (Task 3).
2. **A player who leaves while ahead** — the player still in the game wins; the leaver gets `loss`, `left_early`. Test: `test_leaver_with_top_score_loses` (Task 3).
3. **Late "disconnect" from an old socket after a reconnect** — must not mark the player disconnected. Test: `test_stale_disconnect_is_ignored` (Task 3).
4. **Invalid settings** — artist room with no artists: `POST /rooms` → 422; the same via `update_settings` → `error invalid_message`, socket stays open. Test: `test_invalid_settings_rejected` (Task 6).
5. **Lower-case code in a link** — `/ws/rooms/abc234` joins room `ABC234`. Test: `test_lowercase_code_joins` (Task 6).

Known limitation (accepted): if the server process dies mid-match and nobody reconnects before the room's Redis state expires, its `matches` row stays `in_progress` and is never counted — nothing reads it.

---

### Task 1: Backend test harness

**Files:**
- Create: `backend/requirements-dev.txt`, `backend/pytest.ini`, `backend/tests/__init__.py`, `backend/tests/conftest.py`, `backend/tests/helpers.py`, `backend/tests/test_smoke.py`
- Modify: `COMMANDS.md` (backend "Checks")

**Interfaces:**
- Produces fixtures: `client` (session `TestClient`, one event loop for the whole run), `run(fn, *args)` (runs an async fn on that loop), `db_clean` (truncate tables + flush Redis), `stub_catalog` (music catalog returns seeded songs), `fast_timers` (short engine timers).
- Produces helpers in `tests/helpers.py`: `async make_user(name) -> tuple[str, str]` (user_id, access token), `async seed_songs(n=8) -> None`, `auth(token) -> dict` (headers), `recv_until(ws, type_, where=None) -> dict`.

- [ ] **Step 1: Add dev requirements and pytest config**

`backend/requirements-dev.txt`:
```
-r requirements.txt
pytest==8.3.5
pytest-timeout==2.3.1
```

`backend/pytest.ini`:
```ini
[pytest]
testpaths = tests
pythonpath = .
timeout = 60
```

- [ ] **Step 2: Write conftest and helpers**

`backend/tests/__init__.py`: empty.

`backend/tests/conftest.py`:
```python
"""Test setup: a separate Postgres database and Redis db, one TestClient (so
one event loop) for the whole run, and fixtures that seed data through it.

Run inside the backend container: docker compose exec backend pytest"""

import asyncio
import os

os.environ["DATABASE_URL"] = os.environ.get(
    "TEST_DATABASE_URL", "postgresql+asyncpg://songguessor:songguessor@postgres:5432/songguessor_test"
)
os.environ["REDIS_URL"] = os.environ.get("TEST_REDIS_URL", "redis://redis:6379/15")
os.environ["DEBUG"] = "false"

import asyncpg  # noqa: E402
import pytest  # noqa: E402


def _ensure_test_database() -> None:
    url = os.environ["DATABASE_URL"].replace("postgresql+asyncpg", "postgresql")
    server_url, db_name = url.rsplit("/", 1)

    async def create() -> None:
        conn = await asyncpg.connect(f"{server_url}/postgres")
        try:
            if not await conn.fetchval("SELECT 1 FROM pg_database WHERE datname = $1", db_name):
                await conn.execute(f'CREATE DATABASE "{db_name}"')
        finally:
            await conn.close()

    asyncio.run(create())


@pytest.fixture(scope="session")
def client():
    _ensure_test_database()
    from fastapi.testclient import TestClient

    import app.models  # noqa: F401 — registers every table
    from app.db.base import Base
    from app.db.session import engine
    from app.main import app

    async def reset_schema() -> None:
        async with engine.begin() as conn:
            await conn.run_sync(Base.metadata.drop_all)
            await conn.run_sync(Base.metadata.create_all)

    with TestClient(app) as test_client:
        test_client.portal.call(reset_schema)
        yield test_client


@pytest.fixture
def run(client):
    """Runs an async function on the app's event loop (the DB engine and
    Redis client are bound to it)."""
    return lambda fn, *args: client.portal.call(fn, *args)


@pytest.fixture
def db_clean(run):
    from sqlalchemy import text

    from app.core.redis_client import redis_client
    from app.db.base import Base
    from app.db.session import engine

    async def wipe() -> None:
        tables = ", ".join(t.name for t in Base.metadata.sorted_tables)
        async with engine.begin() as conn:
            await conn.execute(text(f"TRUNCATE {tables} CASCADE"))
        await redis_client.flushdb()

    run(wipe)


@pytest.fixture
def stub_catalog(monkeypatch):
    """Quiz generation uses the songs already in the DB instead of iTunes."""
    from sqlalchemy import select

    from app.models.song import Song
    from app.services import music_catalog_service

    async def songs_in_db(db, *args, **kwargs):
        return list((await db.execute(select(Song))).scalars().all())

    monkeypatch.setattr(music_catalog_service, "import_random_songs", songs_in_db)
    monkeypatch.setattr(music_catalog_service, "import_genre_songs", songs_in_db)
    monkeypatch.setattr(music_catalog_service, "import_artist_songs", songs_in_db)


@pytest.fixture
def fast_timers(monkeypatch):
    from app.services.multiplayer import room_engine

    monkeypatch.setattr(room_engine, "COUNTDOWN_MS", 50)
    monkeypatch.setattr(room_engine, "ANSWER_WINDOW_MS", 3000)
    monkeypatch.setattr(room_engine, "GRACE_MS", 500)
    monkeypatch.setattr(room_engine, "REVEAL_MS", 50)
    monkeypatch.setattr(room_engine, "RECONNECT_GRACE_MS", 2000)


@pytest.fixture
def open_ws(client):
    """open_ws(path, token) connects, sends the auth message and returns the
    socket; every socket is closed when the test ends."""
    with contextlib.ExitStack() as stack:
        def open_(path: str, token: str):
            ws = stack.enter_context(client.websocket_connect(path))
            ws.send_json({"type": "auth", "token": token})
            return ws

        yield open_
```

Add `import contextlib` next to `import asyncio` at the top of conftest.

Note: `fast_timers` imports `app.services.multiplayer.room_engine`, which exists from Task 3. Tests that use it come after Task 3.

`backend/tests/helpers.py`:
```python
from app.core.security import create_access_token
from app.db.session import AsyncSessionLocal
from app.models.artist import Artist
from app.models.song import Song
from app.models.user import User


async def make_user(name: str) -> tuple[str, str]:
    async with AsyncSessionLocal() as db:
        user = User(username=name, email=f"{name}@example.com", hashed_password="x")
        db.add(user)
        await db.commit()
        return str(user.id), create_access_token(str(user.id))


async def seed_songs(n: int = 8) -> None:
    async with AsyncSessionLocal() as db:
        for i in range(n):
            artist = Artist(provider="test", provider_artist_id=f"a{i}", name=f"Artist {i}", genre="Pop")
            db.add(
                Song(
                    provider="test",
                    provider_track_id=f"t{i}",
                    title=f"Song {i}",
                    artist=artist,
                    album=f"Album {i}",
                    genre="Pop",
                    preview_url=f"https://example.com/{i}.m4a",
                )
            )
        await db.commit()


def auth(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


def recv_until(ws, type_: str, where=None) -> dict:
    """Next message of [type_] (matching [where]), skipping others. Unexpected
    errors fail the test straight away instead of hanging until the timeout."""
    while True:
        msg = ws.receive_json()
        if msg["type"] == type_ and (where is None or where(msg)):
            return msg
        if msg["type"] == "error" and type_ != "error":
            raise AssertionError(f"unexpected error while waiting for {type_}: {msg}")
```

- [ ] **Step 3: Write the smoke test**

`backend/tests/test_smoke.py`:
```python
from tests.helpers import auth, make_user


def test_health(client):
    assert client.get("/api/v1/health").json()["status"] == "ok"


def test_authenticated_request(client, run, db_clean):
    _, token = run(make_user, "smoke")
    assert client.get("/api/v1/users/me", headers=auth(token)).json()["username"] == "smoke"
```

- [ ] **Step 4: Install and run**

Run: `cd backend && docker compose exec backend pip install -q -r requirements-dev.txt && docker compose exec backend pytest -q`
Expected: `2 passed`

- [ ] **Step 5: Document the command** — in `COMMANDS.md` §1 "Check / stop" add:
```bash
cd backend && docker compose exec backend pip install -r requirements-dev.txt   # once per container build
cd backend && docker compose exec backend pytest                                 # backend tests (own DB + Redis db 15)
```

- [ ] **Step 6: Commit**
```bash
git add backend/requirements-dev.txt backend/pytest.ini backend/tests COMMANDS.md
git commit -m "Add backend pytest harness"
```

---

### Task 2: Match tables

**Files:**
- Create: `backend/app/models/match.py`, `backend/alembic/versions/e1f2a3b4c5d6_add_matches.py`, `backend/tests/test_match_models.py`
- Modify: `backend/app/models/__init__.py`

**Interfaces:**
- Produces: `Match(id, room_code, kind: MatchKind, quiz_id, status: MatchStatus, started_at, finished_at)`, `MatchPlayer(id, match_id, user_id, session_id, score, placement, result: MatchResult | None, left_early)`, enums `MatchKind{quick, private}`, `MatchStatus{in_progress, finished, abandoned}`, `MatchResult{win, loss, draw}`.

- [ ] **Step 1: Write the failing test** — `backend/tests/test_match_models.py`:
```python
import uuid

from app.db.session import AsyncSessionLocal
from app.models.match import Match, MatchPlayer, MatchStatus
from app.models.quiz import Quiz
from app.models.quiz_session import QuizSession
from tests.helpers import make_user


async def _create_match() -> tuple[str, str]:
    user_id, _ = await make_user("m1")
    async with AsyncSessionLocal() as db:
        quiz = Quiz(source_type="random", difficulty="easy", question_count=1)
        db.add(quiz)
        await db.flush()
        session = QuizSession(user_id=uuid.UUID(user_id), quiz_id=quiz.id)
        match = Match(room_code="ABC234", kind="private", quiz_id=quiz.id)
        db.add_all([session, match])
        await db.flush()
        db.add(MatchPlayer(match_id=match.id, user_id=session.user_id, session_id=session.id))
        await db.commit()
        return str(match.id), match.status.value


def test_match_row_defaults(run, db_clean):
    _, status = run(_create_match)
    assert status == MatchStatus.in_progress.value
```

- [ ] **Step 2: Run to verify it fails**

Run: `docker compose exec backend pytest tests/test_match_models.py -q`
Expected: FAIL — `ModuleNotFoundError: No module named 'app.models.match'`

- [ ] **Step 3: Write the models** — `backend/app/models/match.py`:
```python
import enum
import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, Enum, ForeignKey, Integer, String, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class MatchKind(str, enum.Enum):
    quick = "quick"
    private = "private"


class MatchStatus(str, enum.Enum):
    in_progress = "in_progress"
    finished = "finished"
    abandoned = "abandoned"


class MatchResult(str, enum.Enum):
    win = "win"
    loss = "loss"
    draw = "draw"


class Match(Base):
    """One multiplayer game — docs/superpowers/specs/2026-09-29-multiplayer-design.md.
    The live room lives in Redis; this row is what stats and history read."""

    __tablename__ = "matches"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    room_code: Mapped[str] = mapped_column(String(6))
    kind: Mapped[MatchKind] = mapped_column(Enum(MatchKind, name="match_kind"))
    quiz_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("quizzes.id"), index=True)
    status: Mapped[MatchStatus] = mapped_column(
        Enum(MatchStatus, name="match_status"),
        default=MatchStatus.in_progress,
        server_default=MatchStatus.in_progress.value,
    )
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    finished_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), default=None)


class MatchPlayer(Base):
    __tablename__ = "match_players"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    match_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("matches.id"), index=True)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id"), index=True)
    # the player's ordinary quiz session on the match quiz
    session_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("quiz_sessions.id"), unique=True
    )
    score: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    placement: Mapped[int | None] = mapped_column(Integer, default=None)  # null until finished
    result: Mapped[MatchResult | None] = mapped_column(Enum(MatchResult, name="match_result"), default=None)
    left_early: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false")
```

Add to `backend/app/models/__init__.py` (alphabetical, after `DailyChallenge`):
```python
from app.models.match import Match, MatchPlayer  # noqa: F401
```

- [ ] **Step 4: Write the migration** — `backend/alembic/versions/e1f2a3b4c5d6_add_matches.py`:
```python
"""add matches

Revision ID: e1f2a3b4c5d6
Revises: d4e5f6a7b8c9
Create Date: 2026-09-29 12:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision: str = 'e1f2a3b4c5d6'
down_revision: Union[str, None] = 'd4e5f6a7b8c9'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table('matches',
    sa.Column('id', sa.UUID(), nullable=False),
    sa.Column('room_code', sa.String(length=6), nullable=False),
    sa.Column('kind', sa.Enum('quick', 'private', name='match_kind'), nullable=False),
    sa.Column('quiz_id', sa.UUID(), nullable=False),
    sa.Column('status', sa.Enum('in_progress', 'finished', 'abandoned', name='match_status'), server_default='in_progress', nullable=False),
    sa.Column('started_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.Column('finished_at', sa.DateTime(timezone=True), nullable=True),
    sa.ForeignKeyConstraint(['quiz_id'], ['quizzes.id'], ),
    sa.PrimaryKeyConstraint('id')
    )
    op.create_index('ix_matches_quiz_id', 'matches', ['quiz_id'])
    op.create_table('match_players',
    sa.Column('id', sa.UUID(), nullable=False),
    sa.Column('match_id', sa.UUID(), nullable=False),
    sa.Column('user_id', sa.UUID(), nullable=False),
    sa.Column('session_id', sa.UUID(), nullable=False),
    sa.Column('score', sa.Integer(), server_default='0', nullable=False),
    sa.Column('placement', sa.Integer(), nullable=True),
    sa.Column('result', sa.Enum('win', 'loss', 'draw', name='match_result'), nullable=True),
    sa.Column('left_early', sa.Boolean(), server_default='false', nullable=False),
    sa.ForeignKeyConstraint(['match_id'], ['matches.id'], ),
    sa.ForeignKeyConstraint(['session_id'], ['quiz_sessions.id'], ),
    sa.ForeignKeyConstraint(['user_id'], ['users.id'], ),
    sa.PrimaryKeyConstraint('id'),
    sa.UniqueConstraint('session_id')
    )
    op.create_index('ix_match_players_match_id', 'match_players', ['match_id'])
    op.create_index('ix_match_players_user_id', 'match_players', ['user_id'])


def downgrade() -> None:
    op.drop_table('match_players')
    op.drop_table('matches')
    sa.Enum(name='match_result').drop(op.get_bind())
    sa.Enum(name='match_status').drop(op.get_bind())
    sa.Enum(name='match_kind').drop(op.get_bind())
```

- [ ] **Step 5: Run the test and the migration round-trip**

Run: `docker compose exec backend pytest tests/test_match_models.py -q` → `1 passed`
Run: `docker compose exec backend sh -c "alembic upgrade head && alembic downgrade -1 && alembic upgrade head"` → no errors (dev DB).

- [ ] **Step 6: Commit**
```bash
git add backend/app/models backend/alembic/versions/e1f2a3b4c5d6_add_matches.py backend/tests/test_match_models.py
git commit -m "Add matches and match_players tables"
```

---

### Task 3: Room engine (pure rules)

**Files:**
- Create: `backend/app/services/multiplayer/__init__.py` (empty), `backend/app/services/multiplayer/room_engine.py`, `backend/tests/test_room_engine.py`

**Interfaces:**
- Produces `room_engine`:
  - constants `COUNTDOWN_MS, ANSWER_WINDOW_MS, GRACE_MS, REVEAL_MS, RECONNECT_GRACE_MS, MIN_PLAYERS, QUICK_SETTINGS` (read at call time so tests can patch them)
  - `Player`, `Room` dataclasses; `Room.to_dict() -> dict`, `Room.from_dict(dict) -> Room`
  - `Out(msg: dict, to: str | None = None, close: bool = False)` — `to` is a conn_id or None (everyone)
  - effects `GenerateMatch(kind, host_id, settings, user_ids)`, `SubmitAnswer(user_id, session_id, question_id, selected_song_id, response_time_ms)`, `FinishMatch(match_id, results)`, `AbandonMatch(match_id)`, `DeleteRoom()`
  - `apply(room, event: dict, now: int) -> tuple[list[Out], list[effect]]` (mutates `room`)
  - `next_deadline(room) -> int | None`
  - `invite(room, players: list[tuple[str, str]], now: int) -> None` (quick rooms: pre-list both players)
- Events: `join{user_id,name,conn_id}`, `disconnect{user_id,conn_id}`, `client{user_id,conn_id,msg}`, `tick`, and results `quiz_ready{match_id,questions,sessions}`, `quiz_failed{message}`, `answer_scored{user_id,question_id,is_correct,tier,points,total,streak}`.
- `questions` items: `{"id": str, "public": QuizQuestionPublic as JSON dict, "correct_song_id": str}`.

- [ ] **Step 1: Write the failing tests** — `backend/tests/test_room_engine.py`:
```python
from app.services.multiplayer import room_engine as E
from app.services.multiplayer.room_engine import (
    AbandonMatch, DeleteRoom, FinishMatch, GenerateMatch, Room, SubmitAnswer, apply,
)

SETTINGS = {"source_type": "random", "difficulty": "easy", "question_count": 5}


def mk_room(kind="private", max_players=8):
    return Room(code="ABC234", kind=kind, host_id="a", max_players=max_players, settings=dict(SETTINGS))


def join(room, uid, now=0, conn=None):
    return apply(room, {"type": "join", "user_id": uid, "name": uid.upper(), "conn_id": conn or f"c-{uid}"}, now)


def send(room, uid, msg, now=0, conn=None):
    return apply(room, {"type": "client", "user_id": uid, "conn_id": conn or f"c-{uid}", "msg": msg}, now)


def tick(room, now):
    return apply(room, {"type": "tick"}, now)


def types(outs):
    return [o.msg["type"] for o in outs]


def errors(outs):
    return [o.msg["code"] for o in outs if o.msg["type"] == "error"]


def questions(n=2):
    return [
        {
            "id": f"q{i}",
            "public": {
                "id": f"q{i}", "position": i, "clip_preview_url": "u", "clip_start_offset_ms": 0,
                "options": [
                    {"id": f"s{i}{k}", "title": "t", "artist_name": None, "album": None, "artwork_url": None}
                    for k in range(4)
                ],
            },
            "correct_song_id": f"s{i}0",
        }
        for i in range(n)
    ]


def started(players=("a", "b"), n=2, now=0):
    """Room in round 0's countdown; clip starts at now + COUNTDOWN_MS."""
    room = mk_room()
    for uid in players:
        join(room, uid, now)
    send(room, "a", {"type": "start"}, now)
    apply(room, {"type": "quiz_ready", "match_id": "m1", "questions": questions(n),
                 "sessions": {uid: f"sess-{uid}" for uid in players}}, now)
    return room


def clip(room):
    return room.clip_started_at


def answer(room, uid, song, now, qid=None, rt=1000):
    qid = qid or room.questions[room.round_index]["id"]
    return send(room, uid, {"type": "answer", "question_id": qid, "selected_song_id": song, "response_time_ms": rt}, now)


def scored(room, uid, points, total, correct=True, streak=1, now=0):
    qid = room.questions[room.round_index]["id"]
    return apply(room, {"type": "answer_scored", "user_id": uid, "question_id": qid, "is_correct": correct,
                        "tier": 1 if correct else None, "points": points, "total": total, "streak": streak}, now)


# --- lobby -------------------------------------------------------------------

def test_join_sends_snapshot_and_broadcast():
    room = mk_room()
    outs, _ = join(room, "a")
    assert outs[0].msg["type"] == "room_state" and outs[0].to == "c-a"
    assert outs[0].msg["you"] == "a" and outs[0].msg["host_id"] == "a"
    assert outs[1].msg == {"type": "player_joined", "player": {"user_id": "a", "name": "A", "connected": True,
                                                              "left": False, "answered": False, "score": 0}}
    join(room, "b", now=5)
    assert list(room.players) == ["a", "b"]


def test_room_full_and_game_in_progress():
    room = mk_room(max_players=2)
    join(room, "a"); join(room, "b")
    outs, _ = join(room, "c")
    assert errors(outs) == ["room_full"] and outs[0].close and "c" not in room.players
    room = started()
    outs, _ = join(room, "c")
    assert errors(outs) == ["game_in_progress"]


def test_quick_room_rejects_strangers():
    room = mk_room(kind="quick", max_players=2)
    E.invite(room, [("a", "A"), ("b", "B")], now=0)
    outs, _ = join(room, "c")
    assert errors(outs) == ["not_invited"]


def test_second_connection_replaces_first():
    room = mk_room()
    join(room, "a", conn="old")
    outs, _ = join(room, "a", conn="new")
    old = [o for o in outs if o.to == "old"]
    assert old[0].msg["code"] == "opened_elsewhere" and old[0].close
    assert room.players["a"].conn_id == "new"


def test_stale_disconnect_is_ignored():
    room = mk_room()
    join(room, "a", conn="old")
    join(room, "a", conn="new")
    apply(room, {"type": "disconnect", "user_id": "a", "conn_id": "old"}, 10)
    assert room.players["a"].connected


def test_only_host_starts_and_needs_two_players():
    room = mk_room()
    join(room, "a")
    assert errors(send(room, "a", {"type": "start"})[0]) == ["not_enough_players"]
    join(room, "b")
    assert errors(send(room, "b", {"type": "start"})[0]) == ["not_host"]
    outs, effects = send(room, "a", {"type": "start"})
    assert room.stage == "starting" and types(outs) == ["game_starting"]
    assert effects == [GenerateMatch(kind="private", host_id="a", settings=SETTINGS, user_ids=["a", "b"])]


def test_start_drops_players_still_reconnecting():
    room = mk_room()
    join(room, "a"); join(room, "b"); join(room, "c")
    apply(room, {"type": "disconnect", "user_id": "c", "conn_id": "c-c"}, 1)
    _, effects = send(room, "a", {"type": "start"}, 2)
    assert effects[0].user_ids == ["a", "b"] and "c" not in room.players


def test_update_settings_host_only_in_lobby():
    room = mk_room()
    join(room, "a"); join(room, "b")
    new = dict(SETTINGS, difficulty="hard")
    assert errors(send(room, "b", {"type": "update_settings", "settings": new})[0]) == ["not_host"]
    outs, _ = send(room, "a", {"type": "update_settings", "settings": new})
    assert outs[0].msg == {"type": "settings_changed", "settings": new} and room.settings == new


def test_lobby_grace_expiry_removes_player_and_hands_over_host():
    room = mk_room()
    join(room, "a", 0); join(room, "b", 1); join(room, "c", 2)
    apply(room, {"type": "disconnect", "user_id": "a", "conn_id": "c-a"}, 100)
    assert E.next_deadline(room) == 100 + E.RECONNECT_GRACE_MS
    outs, _ = tick(room, 100 + E.RECONNECT_GRACE_MS)
    assert "a" not in room.players and room.host_id == "b"
    assert {"type": "host_changed", "host_id": "b"} in [o.msg for o in outs]


def test_empty_room_is_deleted():
    room = mk_room()
    join(room, "a")
    _, effects = send(room, "a", {"type": "leave"})
    assert effects == [DeleteRoom()] and room.stage == "closed"


def test_quick_room_autostarts_when_both_connect():
    room = mk_room(kind="quick", max_players=2)
    room.settings = dict(E.QUICK_SETTINGS)
    E.invite(room, [("a", "A"), ("b", "B")], now=0)
    join(room, "a", 1)
    assert room.stage == "lobby"
    _, effects = join(room, "b", 2)
    assert room.stage == "starting" and isinstance(effects[0], GenerateMatch)


def test_quick_room_opponent_never_arrives():
    room = mk_room(kind="quick", max_players=2)
    E.invite(room, [("a", "A"), ("b", "B")], now=0)
    join(room, "a", 1)
    outs, effects = tick(room, E.RECONNECT_GRACE_MS + 1)
    assert "opponent_left" in errors(outs) and DeleteRoom() in effects


# --- rounds ------------------------------------------------------------------

def test_quiz_ready_starts_countdown():
    room = started()
    assert room.stage == "countdown" and room.players["a"].session_id == "sess-a"
    assert room.clip_started_at == E.COUNTDOWN_MS


def test_answer_during_countdown_rejected_then_accepted():
    room = started()
    assert errors(answer(room, "a", "s00", now=10)[0]) == ["round_not_started"]
    outs, effects = answer(room, "a", "s00", now=clip(room) + 1200)
    assert types(outs) == ["player_answered"] and room.stage == "playing"
    assert effects == [SubmitAnswer("a", "sess-a", "q0", "s00", 1000)]


def test_answer_validation():
    room = started()
    t = clip(room) + 100
    assert errors(answer(room, "a", "s00", t, qid="q1")[0]) == ["wrong_question"]
    assert errors(answer(room, "a", "zzz", t)[0]) == ["invalid_option"]
    answer(room, "a", "s00", t)
    assert errors(answer(room, "a", "s01", t)[0]) == ["already_answered"]


def test_response_time_is_capped_against_server_time():
    room = started()
    # server saw 5000 ms; a client claiming 100 ms is raised to 5000 - GRACE_MS
    _, effects = answer(room, "a", "s00", now=clip(room) + 5000, rt=100)
    assert effects[0].response_time_ms == 5000 - E.GRACE_MS
    _, effects = send(room, "b", {"type": "answer", "question_id": "q0", "selected_song_id": "s01"},
                      now=clip(room) + 4000)
    assert effects[0].response_time_ms == 4000


def test_last_answer_closes_round_with_its_points():
    room = started()
    t = clip(room) + 1000
    answer(room, "a", "s00", t); scored(room, "a", 100, 100, now=t)
    answer(room, "b", "s00", t)
    assert room.stage == "playing"  # waits for b's score
    outs, _ = scored(room, "b", 85, 85, now=t)
    result = next(o.msg for o in outs if o.msg["type"] == "round_result")
    points = {r["user_id"]: r["points"] for r in result["results"]}
    assert points == {"a": 100, "b": 85} and result["correct_song_id"] == "s00"
    assert room.stage == "reveal"


def test_timeout_closes_round_and_submits_misses():
    room = started()
    answer(room, "a", "s00", clip(room) + 1000)
    outs, effects = tick(room, clip(room) + E.ANSWER_WINDOW_MS + E.GRACE_MS)
    assert "round_result" in types(outs)
    assert effects == [SubmitAnswer("b", "sess-b", "q0", None, None)]


def test_reveal_then_next_round_then_game_over():
    room = started(n=2)
    t = clip(room) + E.ANSWER_WINDOW_MS + E.GRACE_MS
    tick(room, t)
    outs, _ = tick(room, t + E.REVEAL_MS)
    assert types(outs) == ["round_start"] and outs[0].msg["index"] == 1
    t2 = clip(room) + E.ANSWER_WINDOW_MS + E.GRACE_MS
    tick(room, t2)
    room.players["a"].score = 300
    outs, effects = tick(room, t2 + E.REVEAL_MS)
    over = next(o.msg for o in outs if o.msg["type"] == "game_over")
    assert over["reason"] == "completed" and room.stage == "finished"
    assert [(s["user_id"], s["placement"], s["result"]) for s in over["standings"]] == [("a", 1, "win"), ("b", 2, "loss")]
    assert effects[-1] == FinishMatch("m1", [
        {"user_id": "a", "session_id": "sess-a", "placement": 1, "result": "win", "left_early": False},
        {"user_id": "b", "session_id": "sess-b", "placement": 2, "result": "loss", "left_early": False},
    ])


def test_tie_is_a_draw():
    room = started(n=1)
    t = clip(room) + E.ANSWER_WINDOW_MS + E.GRACE_MS
    tick(room, t)
    outs, _ = tick(room, t + E.REVEAL_MS)
    over = next(o.msg for o in outs if o.msg["type"] == "game_over")
    assert [s["result"] for s in over["standings"]] == ["draw", "draw"]
    assert [s["placement"] for s in over["standings"]] == [1, 1]


def test_leaver_with_top_score_loses():
    room = started()
    room.players["a"].score = 900
    room.players["b"].score = 100
    outs, effects = send(room, "a", {"type": "leave"}, clip(room) + 10)
    over = next(o.msg for o in outs if o.msg["type"] == "game_over")
    assert over["reason"] == "opponent_left"
    by_user = {s["user_id"]: s for s in over["standings"]}
    assert by_user["b"]["result"] == "win" and by_user["a"]["result"] == "loss"
    assert effects[-1].results[1] == {"user_id": "a", "session_id": "sess-a", "placement": 2,
                                      "result": "loss", "left_early": True}


def test_three_players_game_continues_after_one_leaves():
    room = started(players=("a", "b", "c"))
    outs, _ = send(room, "c", {"type": "leave"}, clip(room) + 10)
    assert room.stage == "playing" and "game_over" not in types(outs)
    outs, _ = send(room, "b", {"type": "leave"}, clip(room) + 20)
    over = next(o.msg for o in outs if o.msg["type"] == "game_over")
    assert over["reason"] == "not_enough_players"


def test_disconnect_past_grace_mid_game_counts_as_leaving():
    room = started()
    apply(room, {"type": "disconnect", "user_id": "b", "conn_id": "c-b"}, clip(room) + 10)
    outs, _ = tick(room, clip(room) + 10 + E.RECONNECT_GRACE_MS)
    over = next(o.msg for o in outs if o.msg["type"] == "game_over")
    assert room.players["b"].left and over["standings"][0]["user_id"] == "a"


def test_everyone_gone_abandons_match():
    room = started()
    for uid in ("a", "b"):
        apply(room, {"type": "disconnect", "user_id": uid, "conn_id": f"c-{uid}"}, clip(room))
    outs, effects = tick(room, clip(room) + E.RECONNECT_GRACE_MS)
    assert AbandonMatch("m1") in effects and DeleteRoom() in effects
    assert "game_over" not in types(outs)


def test_reconnect_mid_round_gets_snapshot():
    room = started()
    t = clip(room) + 1000
    answer(room, "b", "s01", t)
    apply(room, {"type": "disconnect", "user_id": "b", "conn_id": "c-b"}, t + 10)
    outs, _ = join(room, "b", t + 500, conn="c-b2")
    snap = outs[0].msg
    assert snap["type"] == "room_state" and snap["stage"] == "playing"
    assert snap["round"]["question"]["id"] == "q0" and snap["round"]["your_answer"] == "s01"
    assert snap["round"]["ms_left"] == E.ANSWER_WINDOW_MS - 1500


def test_play_again_restarts_with_connected_players():
    room = started(players=("a", "b", "c"), n=1)
    t = clip(room) + E.ANSWER_WINDOW_MS + E.GRACE_MS
    tick(room, t); tick(room, t + E.REVEAL_MS)
    apply(room, {"type": "disconnect", "user_id": "c", "conn_id": "c-c"}, t + E.REVEAL_MS + 1)
    outs, effects = send(room, "a", {"type": "play_again"}, t + E.REVEAL_MS + 2)
    assert room.stage == "starting" and effects[0].user_ids == ["a", "b"]
    assert room.players["a"].score == 0 and room.game_over is None


def test_quiz_failed_returns_to_lobby():
    room = mk_room()
    join(room, "a"); join(room, "b")
    send(room, "a", {"type": "start"})
    outs, _ = apply(room, {"type": "quiz_failed", "message": "Not enough songs"}, 5)
    assert room.stage == "lobby"
    assert [o.to for o in outs if o.msg["type"] == "error"] == ["c-a"]
    assert sorted(o.to for o in outs if o.msg["type"] == "room_state") == ["c-a", "c-b"]


def test_quick_game_over_closes_sockets_and_room():
    room = started(n=1)
    room.kind = "quick"
    t = clip(room) + E.ANSWER_WINDOW_MS + E.GRACE_MS
    tick(room, t)
    outs, effects = tick(room, t + E.REVEAL_MS)
    over = next(o for o in outs if o.msg["type"] == "game_over")
    assert over.close and over.to is None and effects[-1] == DeleteRoom()


def test_room_round_trips_through_dict():
    room = started()
    assert Room.from_dict(room.to_dict()) == room
```

- [ ] **Step 2: Run to verify it fails**

Run: `docker compose exec backend pytest tests/test_room_engine.py -q`
Expected: FAIL — `ModuleNotFoundError: No module named 'app.services.multiplayer'`

- [ ] **Step 3: Write the engine** — `backend/app/services/multiplayer/room_engine.py`:
```python
"""Rules for one live multiplayer room — a pure state machine, no I/O.

apply(room, event, now) mutates [room] and returns (outbound messages,
effects). room_hub.py loads and saves the room, delivers the messages,
performs the effects (DB work) and feeds their results back as events.
Spec: docs/superpowers/specs/2026-09-29-multiplayer-design.md."""

from __future__ import annotations

import dataclasses
from dataclasses import dataclass, field

# Timers (ms). Read at call time, so tests can shorten them.
COUNTDOWN_MS = 3000
ANSWER_WINDOW_MS = 15000
# Network allowance after the answer window — and the most a client's own
# response time may undercut what the server measured.
GRACE_MS = 1500
REVEAL_MS = 4000
RECONNECT_GRACE_MS = 30000
MIN_PLAYERS = 2

QUICK_SETTINGS = {"source_type": "random", "difficulty": "mixed", "question_count": 10}

_ROUND_STAGES = ("countdown", "playing", "reveal")


@dataclass
class Player:
    user_id: str
    name: str
    joined_at: int
    conn_id: str | None = None
    connected: bool = False
    disconnected_at: int | None = None
    left: bool = False  # left a match in progress: loss, left_early
    session_id: str | None = None  # set once the match's quiz exists
    score: int = 0
    correct: int = 0
    best_streak: int = 0
    # this round's answer {"selected_song_id", "is_correct", "tier", "points"}; None = not answered
    answer: dict | None = None


@dataclass
class Room:
    code: str
    kind: str  # "private" | "quick"
    host_id: str
    max_players: int
    settings: dict
    stage: str = "lobby"  # lobby, starting, countdown, playing, reveal, finished, closed
    players: dict[str, Player] = field(default_factory=dict)  # in join order
    match_id: str | None = None
    questions: list[dict] = field(default_factory=list)  # {"id", "public", "correct_song_id"}
    round_index: int = -1
    clip_started_at: int | None = None
    deadline: int | None = None  # when the current stage's timer fires
    game_over: dict | None = None  # last game_over message, for reconnect snapshots

    def to_dict(self) -> dict:
        return dataclasses.asdict(self)

    @classmethod
    def from_dict(cls, data: dict) -> Room:
        data = dict(data)
        data["players"] = {uid: Player(**p) for uid, p in data["players"].items()}
        return cls(**data)


@dataclass
class Out:
    msg: dict
    to: str | None = None  # a conn_id, or None for everyone in the room
    close: bool = False  # close the recipient's socket after sending


@dataclass
class GenerateMatch:
    kind: str
    host_id: str
    settings: dict
    user_ids: list[str]


@dataclass
class SubmitAnswer:
    user_id: str
    session_id: str
    question_id: str
    selected_song_id: str | None
    response_time_ms: int | None


@dataclass
class FinishMatch:
    match_id: str
    results: list[dict]  # {"user_id", "session_id", "placement", "result", "left_early"}


@dataclass
class AbandonMatch:
    match_id: str


@dataclass
class DeleteRoom:
    pass


class _Step:
    def __init__(self) -> None:
        self.outs: list[Out] = []
        self.effects: list = []

    def send(self, msg: dict, to: str | None = None, close: bool = False) -> None:
        self.outs.append(Out(msg, to, close))

    def error(self, conn_id: str | None, code: str, message: str, close: bool = False) -> None:
        self.send({"type": "error", "code": code, "message": message}, conn_id, close)


# Results of work started earlier. They're applied before timers advance, so
# a round that is only waiting for its last answer's score closes after it.
_RESULT_EVENTS = ("quiz_ready", "quiz_failed", "answer_scored")


def apply(room: Room, event: dict, now: int) -> tuple[list[Out], list]:
    step = _Step()
    if event["type"] in _RESULT_EVENTS:
        _EVENTS[event["type"]](room, event, now, step)
        _advance(room, now, step)
    else:
        _advance(room, now, step)
        if event["type"] != "tick" and room.stage != "closed":
            _EVENTS[event["type"]](room, event, now, step)
    return step.outs, step.effects


def next_deadline(room: Room) -> int | None:
    times = [
        p.disconnected_at + RECONNECT_GRACE_MS
        for p in room.players.values()
        if not p.connected and not p.left and p.disconnected_at is not None
    ]
    if room.deadline is not None:
        times.append(room.deadline)
    return min(times, default=None)


def invite(room: Room, players: list[tuple[str, str]], now: int) -> None:
    """Pre-lists a quick match's two players; each gets the reconnect grace to arrive."""
    for i, (user_id, name) in enumerate(players):
        room.players[user_id] = Player(user_id=user_id, name=name, joined_at=now + i, disconnected_at=now)


# --- helpers -----------------------------------------------------------------

def _participants(room: Room) -> list[Player]:
    return [p for p in room.players.values() if p.session_id is not None]


def _active(room: Room) -> list[Player]:
    return [p for p in _participants(room) if not p.left]


def _public(p: Player) -> dict:
    return {"user_id": p.user_id, "name": p.name, "connected": p.connected, "left": p.left,
            "answered": p.answer is not None, "score": p.score}


def _standings(room: Room) -> list[dict]:
    ranked = sorted(_participants(room), key=lambda p: -p.score)
    return [{"user_id": p.user_id, "name": p.name, "score": p.score} for p in ranked]


def _snapshot(room: Room, p: Player, now: int) -> dict:
    round_info = None
    if room.stage in _ROUND_STAGES:
        q = room.questions[room.round_index]
        round_info = {
            "index": room.round_index,
            "count": len(room.questions),
            "question": q["public"],
            "starts_in_ms": max(0, room.clip_started_at - now),
            "ms_left": max(0, room.clip_started_at + ANSWER_WINDOW_MS - now),
            "answered": p.answer is not None,
            "your_answer": p.answer["selected_song_id"] if p.answer else None,
        }
    return {
        "type": "room_state", "code": room.code, "kind": room.kind, "host_id": room.host_id,
        "max_players": room.max_players, "settings": room.settings, "stage": room.stage, "you": p.user_id,
        "players": [_public(q) for q in room.players.values()], "round": round_info, "game_over": room.game_over,
    }


def placements(players: list[Player]) -> list[tuple[Player, int, str]]:
    """Active players first by score (ties share a placement; a shared 1st is a
    draw), then players who left — always a loss."""
    active = sorted((p for p in players if not p.left), key=lambda p: -p.score)
    gone = sorted((p for p in players if p.left), key=lambda p: -p.score)
    top_count = sum(1 for p in active if p.score == active[0].score) if active else 0
    rows = []
    for p in active:
        place = 1 + sum(1 for q in active if q.score > p.score)
        result = "loss" if place > 1 else ("win" if top_count == 1 else "draw")
        rows.append((p, place, result))
    for p in gone:
        rows.append((p, len(active) + 1 + sum(1 for q in gone if q.score > p.score), "loss"))
    return rows


def _close(room: Room, step: _Step) -> None:
    room.stage = "closed"
    room.deadline = None
    step.effects.append(DeleteRoom())


def _handover_host(room: Room, leaving_id: str, step: _Step) -> None:
    if room.host_id != leaving_id:
        return
    candidates = sorted(
        (p for p in room.players.values() if p.user_id != leaving_id and not p.left),
        key=lambda p: (not p.connected, p.joined_at),
    )
    if candidates:
        room.host_id = candidates[0].user_id
        step.send({"type": "host_changed", "host_id": room.host_id})


def _remove(room: Room, p: Player, step: _Step) -> None:
    """Out of the room entirely (lobby / finished)."""
    del room.players[p.user_id]
    step.send({"type": "player_left", "user_id": p.user_id, "temporary": False})
    if not room.players:
        _close(room, step)
    elif room.kind == "quick" and room.stage == "lobby":
        step.error(None, "opponent_left", "Your opponent didn't join", close=True)
        _close(room, step)
    else:
        _handover_host(room, p.user_id, step)


def _mark_left(room: Room, p: Player, step: _Step) -> None:
    """Out of a match in progress; stays in the results as a loss."""
    p.left = True
    p.connected = False
    step.send({"type": "player_left", "user_id": p.user_id, "temporary": False})
    _handover_host(room, p.user_id, step)


def _drop(room: Room, players: list[Player], now: int, step: _Step) -> None:
    """[players] leave together — so two who time out at the same moment
    abandon the match rather than one of them winning it."""
    if room.stage in ("lobby", "finished"):
        for p in players:
            if room.stage != "closed":
                _remove(room, p, step)
        return
    for p in players:
        _mark_left(room, p, step)
    if room.stage != "starting":  # while starting, quiz_ready does this check
        _check_enough(room, now, step)


def _check_enough(room: Room, now: int, step: _Step) -> None:
    active = _active(room)
    if not active:
        if room.match_id:
            step.effects.append(AbandonMatch(room.match_id))
        _close(room, step)
    elif len(active) < MIN_PLAYERS:
        _finish(room, "opponent_left" if len(_participants(room)) == 2 else "not_enough_players", step)
    else:
        _maybe_close_early(room, now)


def _maybe_close_early(room: Room, now: int) -> None:
    """Every connected player has answered: close the round on the next advance."""
    if room.stage == "playing" and all(p.answer is not None for p in _active(room) if p.connected):
        room.deadline = now


def _advance(room: Room, now: int, step: _Step) -> None:
    expired = [
        p for p in room.players.values()
        if not p.connected and not p.left and p.disconnected_at is not None
        and now >= p.disconnected_at + RECONNECT_GRACE_MS
    ]
    if expired:
        _drop(room, expired, now, step)
    while room.stage != "closed" and room.deadline is not None and now >= room.deadline:
        stage, room.deadline = room.stage, None
        if stage == "countdown":
            room.stage = "playing"
            room.deadline = room.clip_started_at + ANSWER_WINDOW_MS + GRACE_MS
        elif stage == "playing":
            _close_round(room, now, step)
        elif stage == "reveal":
            if room.round_index + 1 < len(room.questions):
                _start_round(room, now, step)
            else:
                _finish(room, "completed", step)


def _begin_start(room: Room, step: _Step) -> None:
    for uid in [uid for uid, p in room.players.items() if not p.connected]:
        del room.players[uid]
        step.send({"type": "player_left", "user_id": uid, "temporary": False})
    for p in room.players.values():
        p.left, p.session_id, p.answer = False, None, None
        p.score = p.correct = p.best_streak = 0
    room.stage = "starting"
    room.match_id, room.questions, room.round_index = None, [], -1
    room.clip_started_at = room.deadline = room.game_over = None
    count = None if room.settings["source_type"] == "pack" else room.settings["question_count"]
    step.send({"type": "game_starting", "question_count": count})
    step.effects.append(GenerateMatch(room.kind, room.host_id, room.settings, list(room.players)))


def _start_round(room: Room, now: int, step: _Step) -> None:
    room.round_index += 1
    for p in room.players.values():
        p.answer = None
    room.clip_started_at = now + COUNTDOWN_MS
    room.stage = "countdown"
    room.deadline = room.clip_started_at
    step.send({
        "type": "round_start", "index": room.round_index, "count": len(room.questions),
        "question": room.questions[room.round_index]["public"],
        "starts_in_ms": COUNTDOWN_MS, "answer_window_ms": ANSWER_WINDOW_MS,
    })


def _close_round(room: Room, now: int, step: _Step) -> None:
    q = room.questions[room.round_index]
    for p in _active(room):
        if p.answer is None:
            p.answer = {"selected_song_id": None, "is_correct": False, "tier": None, "points": 0}
            step.effects.append(SubmitAnswer(p.user_id, p.session_id, q["id"], None, None))
    room.stage = "reveal"
    room.deadline = now + REVEAL_MS
    step.send({
        "type": "round_result", "index": room.round_index, "correct_song_id": q["correct_song_id"],
        "results": [
            {"user_id": p.user_id, "selected_song_id": p.answer["selected_song_id"],
             "is_correct": p.answer["is_correct"], "tier": p.answer["tier"], "points": p.answer["points"],
             "total": p.score}
            for p in _participants(room) if p.answer is not None
        ],
        "standings": _standings(room),
    })


def _finish(room: Room, reason: str, step: _Step) -> None:
    rows = placements(_participants(room))
    room.stage = "finished"
    room.deadline = None
    msg = {
        "type": "game_over", "match_id": room.match_id, "reason": reason,
        "standings": [
            {"user_id": p.user_id, "name": p.name, "score": p.score, "correct": p.correct,
             "best_streak": p.best_streak, "placement": place, "result": result}
            for p, place, result in rows
        ],
    }
    room.game_over = msg
    step.effects.append(FinishMatch(room.match_id, [
        {"user_id": p.user_id, "session_id": p.session_id, "placement": place, "result": result,
         "left_early": p.left}
        for p, place, result in rows
    ]))
    if room.kind == "quick":
        step.send(msg, close=True)
        _close(room, step)
    else:
        step.send(msg)


# --- events ------------------------------------------------------------------

def _on_join(room: Room, e: dict, now: int, step: _Step) -> None:
    uid, conn = e["user_id"], e["conn_id"]
    p = room.players.get(uid)
    if p is None:
        if room.kind == "quick":
            return step.error(conn, "not_invited", "This match is for two other players", close=True)
        if room.stage != "lobby":
            return step.error(conn, "game_in_progress", "This game has already started", close=True)
        if len(room.players) >= room.max_players:
            return step.error(conn, "room_full", "This room is full", close=True)
        p = Player(user_id=uid, name=e["name"], joined_at=now)
        room.players[uid] = p
    elif p.left:
        return step.error(conn, "left_match", "You left this match", close=True)
    elif p.connected and p.conn_id != conn:
        step.error(p.conn_id, "opened_elsewhere", "This room was opened on another device or tab", close=True)
    p.conn_id, p.connected, p.disconnected_at = conn, True, None
    step.send(_snapshot(room, p, now), to=conn)
    step.send({"type": "player_joined", "player": _public(p)})
    everyone_here = all(q.connected for q in room.players.values())
    if room.kind == "quick" and room.stage == "lobby" and len(room.players) == MIN_PLAYERS and everyone_here:
        _begin_start(room, step)


def _on_disconnect(room: Room, e: dict, now: int, step: _Step) -> None:
    p = room.players.get(e["user_id"])
    if p is None or p.conn_id != e["conn_id"] or not p.connected:
        return  # an older socket of a player who already reconnected, or already gone
    p.connected, p.disconnected_at = False, now
    step.send({"type": "player_left", "user_id": p.user_id, "temporary": True})
    _maybe_close_early(room, now)


def _on_client(room: Room, e: dict, now: int, step: _Step) -> None:
    p = room.players.get(e["user_id"])
    if p is None or p.conn_id != e["conn_id"] or not p.connected:
        return
    _CLIENT[e["msg"]["type"]](room, p, e["msg"], now, step)


def _on_quiz_ready(room: Room, e: dict, now: int, step: _Step) -> None:
    if room.stage != "starting":
        step.effects.append(AbandonMatch(e["match_id"]))  # everyone left while it was generated
        return
    room.match_id, room.questions = e["match_id"], e["questions"]
    for uid, session_id in e["sessions"].items():
        if uid in room.players:
            room.players[uid].session_id = session_id
    if len(_active(room)) < MIN_PLAYERS:
        _check_enough(room, now, step)
    else:
        _start_round(room, now, step)


def _on_quiz_failed(room: Room, e: dict, now: int, step: _Step) -> None:
    if room.stage != "starting":
        return
    room.stage = "lobby"
    host = room.players.get(room.host_id)
    step.error(host.conn_id if host else None, "quiz_failed", e["message"])
    for p in room.players.values():
        if p.connected:
            step.send(_snapshot(room, p, now), to=p.conn_id)


def _on_answer_scored(room: Room, e: dict, now: int, step: _Step) -> None:
    p = room.players.get(e["user_id"])
    if p is None:
        return
    p.score = e["total"]
    p.correct += 1 if e["is_correct"] else 0
    p.best_streak = max(p.best_streak, e["streak"])
    current = room.questions[room.round_index]["id"] if room.round_index >= 0 else None
    if p.answer is not None and e["question_id"] == current:
        p.answer.update(is_correct=e["is_correct"], tier=e["tier"], points=e["points"])


_EVENTS = {
    "join": _on_join, "disconnect": _on_disconnect, "client": _on_client,
    "quiz_ready": _on_quiz_ready, "quiz_failed": _on_quiz_failed, "answer_scored": _on_answer_scored,
}


# --- client messages ---------------------------------------------------------

def _host_only(room: Room, p: Player, step: _Step) -> bool:
    if p.user_id != room.host_id:
        step.error(p.conn_id, "not_host", "Only the host can do that")
        return False
    return True


def _c_update_settings(room: Room, p: Player, msg: dict, now: int, step: _Step) -> None:
    if not _host_only(room, p, step):
        return
    if room.kind == "quick" or room.stage != "lobby":
        return step.error(p.conn_id, "not_allowed", "Settings can only change in a private room's lobby")
    room.settings = msg["settings"]
    step.send({"type": "settings_changed", "settings": room.settings})


def _c_start(room: Room, p: Player, msg: dict, now: int, step: _Step) -> None:
    if not _host_only(room, p, step):
        return
    if room.stage != "lobby":
        return step.error(p.conn_id, "not_allowed", "The game has already started")
    if sum(1 for q in room.players.values() if q.connected) < MIN_PLAYERS:
        return step.error(p.conn_id, "not_enough_players", "Wait for at least one more player")
    _begin_start(room, step)


def _c_play_again(room: Room, p: Player, msg: dict, now: int, step: _Step) -> None:
    if not _host_only(room, p, step):
        return
    if room.kind == "quick" or room.stage != "finished":
        return step.error(p.conn_id, "not_allowed", "Play again is available after a private game")
    for uid in [uid for uid, q in room.players.items() if q.left]:
        del room.players[uid]
    if sum(1 for q in room.players.values() if q.connected) < MIN_PLAYERS:
        return step.error(p.conn_id, "not_enough_players", "Wait for at least one more player")
    _begin_start(room, step)


def _c_leave(room: Room, p: Player, msg: dict, now: int, step: _Step) -> None:
    _drop(room, [p], now, step)


def _c_answer(room: Room, p: Player, msg: dict, now: int, step: _Step) -> None:
    if p.session_id is None or p.left:
        return step.error(p.conn_id, "not_in_match", "You're not playing this match")
    if room.stage == "countdown":
        return step.error(p.conn_id, "round_not_started", "The clip hasn't started yet")
    if room.stage != "playing":
        return step.error(p.conn_id, "round_closed", "This round is over")
    q = room.questions[room.round_index]
    if msg["question_id"] != q["id"]:
        return step.error(p.conn_id, "wrong_question", "That isn't the current question")
    if p.answer is not None:
        return step.error(p.conn_id, "already_answered", "You already answered this round")
    selected = msg.get("selected_song_id")
    if selected is not None and selected not in {o["id"] for o in q["public"]["options"]}:
        return step.error(p.conn_id, "invalid_option", "That isn't one of the options")
    server_rt = now - room.clip_started_at
    client_rt = msg.get("response_time_ms")
    rt = server_rt if client_rt is None else max(client_rt, server_rt - GRACE_MS)
    p.answer = {"selected_song_id": selected, "is_correct": False, "tier": None, "points": 0}
    step.effects.append(SubmitAnswer(p.user_id, p.session_id, q["id"], selected, max(rt, 0)))
    step.send({"type": "player_answered", "user_id": p.user_id})
    _maybe_close_early(room, now)


_CLIENT = {
    "update_settings": _c_update_settings, "start": _c_start, "play_again": _c_play_again,
    "leave": _c_leave, "answer": _c_answer,
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `docker compose exec backend pytest tests/test_room_engine.py -q`
Expected: all pass. If one fails, fix the engine (the tests encode the spec), not the test — unless the test contradicts the spec.

- [ ] **Step 5: Commit**
```bash
git add backend/app/services/multiplayer backend/tests/test_room_engine.py
git commit -m "Add multiplayer room engine"
```

---

### Task 4: Match store and scoring hooks

**Files:**
- Create: `backend/app/services/multiplayer/match_store.py`, `backend/tests/test_match_store.py`
- Modify: `backend/app/services/quiz_service.py` (`complete_session`), `backend/app/services/leaderboard_service.py` (`rebuild_from_db`)

**Interfaces:**
- Consumes: `Match`, `MatchPlayer` (Task 2); `quiz_service.generate_quiz`, `get_quiz_public`, `complete_session`; `quiz_pack_service.generate_pack_quiz`.
- Produces `match_store`:
  - `async generate_match(db, room_code, kind, host_id, settings, user_ids) -> tuple[str, list[dict], dict[str, str]]` → `(match_id, questions, {user_id: session_id})`; raises `quiz_service.QuizError`.
  - `async finish_match(db, match_id: str, results: list[dict]) -> None`
  - `async abandon_match(db, match_id: str) -> None`
  - `async is_match_session(db, session_id: uuid.UUID) -> bool`, `async is_match_quiz(db, quiz_id: uuid.UUID) -> bool`
- Produces: `quiz_service.complete_session(db, user_id, session_id, extra_modes: Sequence[str] = ())`.

- [ ] **Step 1: Write the failing tests** — `backend/tests/test_match_store.py`:
```python
import uuid

import pytest
from sqlalchemy import select

from app.core.redis_client import redis_client
from app.db.session import AsyncSessionLocal
from app.models.match import Match, MatchPlayer
from app.models.quiz_session import QuizSession
from app.schemas.quiz import AnswerSubmitRequest
from app.services import leaderboard_service, quiz_service
from app.services.multiplayer import match_store
from tests.helpers import make_user, seed_songs

pytestmark = pytest.mark.usefixtures("db_clean", "stub_catalog")
SETTINGS = {"source_type": "random", "difficulty": "easy", "question_count": 5}


async def _play_and_finish():
    await seed_songs()
    a, _ = await make_user("ann")
    b, _ = await make_user("ben")
    async with AsyncSessionLocal() as db:
        match_id, questions, sessions = await match_store.generate_match(db, "ABC234", "private", a, SETTINGS, [a, b])
        q = questions[0]
        await quiz_service.submit_answer(db, uuid.UUID(a), uuid.UUID(sessions[a]), AnswerSubmitRequest(
            question_id=q["id"], selected_song_id=q["correct_song_id"], response_time_ms=1000))
        await match_store.finish_match(db, match_id, [
            {"user_id": a, "session_id": sessions[a], "placement": 1, "result": "win", "left_early": False},
            {"user_id": b, "session_id": sessions[b], "placement": 2, "result": "loss", "left_early": True},
        ])
    async with AsyncSessionLocal() as db:
        match = await db.get(Match, uuid.UUID(match_id))
        players = (await db.execute(select(MatchPlayer).order_by(MatchPlayer.placement))).scalars().all()
        completed = (await db.execute(select(QuizSession.completed_at))).scalars().all()
    rank = await leaderboard_service.get_rank(uuid.UUID(a), "multiplayer", "all_time")
    return a, match, players, completed, questions, rank


def test_generate_and_finish_match(run):
    a, match, players, completed, questions, rank = run(_play_and_finish)
    assert len(questions) == 5 and len(questions[0]["public"]["options"]) == 4
    assert questions[0]["correct_song_id"] in {o["id"] for o in questions[0]["public"]["options"]}
    assert match.status.value == "finished" and match.finished_at is not None
    assert [(str(p.user_id), p.result.value, p.left_early) for p in players][0] == (a, "win", False)
    assert players[0].score > 0 and players[1].left_early
    assert all(c is not None for c in completed)
    assert rank == (1, players[0].score)


async def _abandon():
    await seed_songs()
    a, _ = await make_user("ann")
    b, _ = await make_user("ben")
    async with AsyncSessionLocal() as db:
        match_id, _, sessions = await match_store.generate_match(db, "ABC234", "quick", a, SETTINGS, [a, b])
        await match_store.abandon_match(db, match_id)
        match = await db.get(Match, uuid.UUID(match_id))
        is_session = await match_store.is_match_session(db, uuid.UUID(sessions[a]))
        is_quiz = await match_store.is_match_quiz(db, match.quiz_id)
        return match.status.value, is_session, is_quiz


def test_abandon_and_lookups(run):
    assert run(_abandon) == ("abandoned", True, True)


async def _rebuild():
    a, *_ = await _play_and_finish()
    await redis_client.flushdb()
    async with AsyncSessionLocal() as db:
        await leaderboard_service.rebuild_from_db(db)
    return await leaderboard_service.get_rank(uuid.UUID(a), "multiplayer", "all_time")


def test_rebuild_keeps_multiplayer_board(run):
    rank, points = run(_rebuild)
    assert rank == 1 and points > 0
```

- [ ] **Step 2: Run to verify it fails**

Run: `docker compose exec backend pytest tests/test_match_store.py -q`
Expected: FAIL — `ImportError: cannot import name 'match_store'`

- [ ] **Step 3: Add `extra_modes` to `complete_session`** in `backend/app/services/quiz_service.py`:

Signature becomes:
```python
async def complete_session(
    db: AsyncSession, user_id: uuid.UUID, session_id: uuid.UUID, extra_modes: Sequence[str] = ()
) -> QuizSession:
    """[extra_modes] are further leaderboards the score counts toward
    (multiplayer matches add "multiplayer")."""
```
and the leaderboard call becomes:
```python
    await leaderboard_service.record_session(
        session.user_id,
        [quiz.source_type.value, quiz.game_mode.value, *extra_modes],
        session.score,
        session.completed_at,
    )
```
Add `from collections.abc import Sequence` to the imports.

- [ ] **Step 4: Make `rebuild_from_db` keep the multiplayer board** in `backend/app/services/leaderboard_service.py` — replace the query and loop:
```python
    rows = (
        await db.execute(
            select(
                QuizSession.user_id, Quiz.source_type, Quiz.game_mode, QuizSession.score,
                QuizSession.completed_at, MatchPlayer.id,
            )
            .join(Quiz, Quiz.id == QuizSession.quiz_id)
            .outerjoin(MatchPlayer, MatchPlayer.session_id == QuizSession.id)
            .where(QuizSession.completed_at.is_not(None))
        )
    ).all()
    for user_id, source_type, game_mode, score, completed_at, match_player_id in rows:
        modes = [source_type.value, game_mode.value]
        if match_player_id is not None:
            modes.append("multiplayer")
        await record_session(user_id, modes, score, completed_at)
    return len(rows)
```
Add `from app.models.match import MatchPlayer` to the imports.

- [ ] **Step 5: Write the match store** — `backend/app/services/multiplayer/match_store.py`:
```python
"""Postgres side of multiplayer: the match quiz, one quiz session per player,
and the recorded results. Scoring itself stays in quiz_service."""

import uuid
from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.match import Match, MatchPlayer, MatchStatus
from app.models.quiz import QuizQuestion
from app.models.quiz_session import QuizSession
from app.schemas.quiz import QuizCreateRequest
from app.services import quiz_pack_service, quiz_service


async def generate_match(
    db: AsyncSession, room_code: str, kind: str, host_id: str, settings: dict, user_ids: list[str]
) -> tuple[str, list[dict], dict[str, str]]:
    """Builds one quiz for everyone. Returns (match_id, questions, {user_id:
    session_id}); each question carries its correct_song_id, which stays on
    the server until the round's reveal. Raises quiz_service.QuizError."""
    host = uuid.UUID(host_id)
    if settings["source_type"] == "pack":
        quiz = await quiz_pack_service.generate_pack_quiz(db, host, uuid.UUID(settings["pack_id"]))
    else:
        quiz = await quiz_service.generate_quiz(db, host, QuizCreateRequest(
            source_type=settings["source_type"],
            difficulty=settings["difficulty"],
            question_count=settings["question_count"],
            provider_artist_ids=settings.get("provider_artist_ids", []),
            genre_names=settings.get("genre_names", []),
            playlist_ids=settings.get("playlist_ids", []),
        ))
    public = await quiz_service.get_quiz_public(db, quiz.id)
    answers = dict(
        (await db.execute(select(QuizQuestion.id, QuizQuestion.song_id).where(QuizQuestion.quiz_id == quiz.id))).all()
    )

    match = Match(room_code=room_code, kind=kind, quiz_id=quiz.id)
    db.add(match)
    await db.flush()
    sessions = {}
    for user_id in user_ids:
        session = QuizSession(user_id=uuid.UUID(user_id), quiz_id=quiz.id)
        db.add(session)
        await db.flush()
        db.add(MatchPlayer(match_id=match.id, user_id=session.user_id, session_id=session.id))
        sessions[user_id] = str(session.id)
    await db.commit()

    questions = [
        {"id": str(q.id), "public": q.model_dump(mode="json"), "correct_song_id": str(answers[q.id])}
        for q in public.questions
    ]
    return str(match.id), questions, sessions


async def finish_match(db: AsyncSession, match_id: str, results: list[dict]) -> None:
    for r in results:
        session = await quiz_service.complete_session(
            db, uuid.UUID(r["user_id"]), uuid.UUID(r["session_id"]), extra_modes=["multiplayer"]
        )
        player = await db.scalar(select(MatchPlayer).where(MatchPlayer.session_id == session.id))
        player.score = session.score
        player.placement = r["placement"]
        player.result = r["result"]
        player.left_early = r["left_early"]
    match = await db.get(Match, uuid.UUID(match_id))
    match.status = MatchStatus.finished
    match.finished_at = datetime.now(timezone.utc)
    await db.commit()


async def abandon_match(db: AsyncSession, match_id: str) -> None:
    match = await db.get(Match, uuid.UUID(match_id))
    match.status = MatchStatus.abandoned
    match.finished_at = datetime.now(timezone.utc)
    await db.commit()


async def is_match_session(db: AsyncSession, session_id: uuid.UUID) -> bool:
    return await db.scalar(select(MatchPlayer.id).where(MatchPlayer.session_id == session_id)) is not None


async def is_match_quiz(db: AsyncSession, quiz_id: uuid.UUID) -> bool:
    return await db.scalar(select(Match.id).where(Match.quiz_id == quiz_id).limit(1)) is not None
```

- [ ] **Step 6: Run tests**

Run: `docker compose exec backend pytest -q`
Expected: all pass.

- [ ] **Step 7: Commit**
```bash
git add backend/app/services backend/tests/test_match_store.py
git commit -m "Add match store; count match scores on a multiplayer leaderboard"
```

---

### Task 5: Room hub (Redis state, driver loop, fan-out)

**Files:**
- Create: `backend/app/services/multiplayer/room_hub.py`, `backend/tests/test_room_hub.py`

**Interfaces:**
- Consumes: `room_engine` (Task 3), `match_store` (Task 4), `quiz_service.submit_answer`.
- Produces `room_hub`:
  - `now_ms() -> int`; key helpers `state_key(code)`, `inbox_key(code)`, `events_channel(code)`, `driver_key(code)`; `RELEASE_SCRIPT` (Lua compare-and-delete)
  - `async create_room(kind, host_id, max_players, settings) -> Room` (unique code, saved)
  - `async load_room(code) -> Room | None`, `async save_room(room) -> None`
  - `async push_event(code, event: dict) -> None`
  - `async ensure_driver(code) -> None` (starts the room's loop in this process if no process holds its lock)
- Published envelope on `room:{code}:events`: `{"to": conn_id | null, "close": bool, "msg": {...}}`.

- [ ] **Step 1: Write the failing test** — drives a room through the hub with no sockets, by subscribing to the channel directly. `backend/tests/test_room_hub.py`:
```python
import asyncio
import json

import pytest

from app.core.redis_client import redis_client
from app.services.multiplayer import room_hub
from tests.helpers import make_user, seed_songs

pytestmark = pytest.mark.usefixtures("db_clean", "stub_catalog", "fast_timers")
SETTINGS = {"source_type": "random", "difficulty": "easy", "question_count": 5}


async def _next(pubsub, type_):
    while True:
        message = await pubsub.get_message(ignore_subscribe_messages=True, timeout=5)
        assert message is not None, f"timed out waiting for {type_}"
        envelope = json.loads(message["data"])
        if envelope["msg"]["type"] == type_:
            return envelope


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
```

- [ ] **Step 2: Run to verify it fails**

Run: `docker compose exec backend pytest tests/test_room_hub.py -q`
Expected: FAIL — `ImportError: cannot import name 'room_hub'`

- [ ] **Step 3: Write the hub** — `backend/app/services/multiplayer/room_hub.py`:
```python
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

from app.core.redis_client import redis_client
from app.db.session import AsyncSessionLocal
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
```

- [ ] **Step 4: Run tests**

Run: `docker compose exec backend pytest -q`
Expected: all pass.

- [ ] **Step 5: Commit**
```bash
git add backend/app/services/multiplayer/room_hub.py backend/tests/test_room_hub.py
git commit -m "Add room hub: Redis state, per-room driver, pub/sub fan-out"
```

---

### Task 6: Room REST + WebSocket endpoints, match-quiz protection

**Files:**
- Create: `backend/app/schemas/multiplayer.py`, `backend/app/api/v1/endpoints/rooms.py`, `backend/app/api/v1/endpoints/ws.py`, `backend/tests/test_rooms_ws.py`
- Modify: `backend/app/api/v1/router.py`, `backend/app/api/v1/endpoints/quizzes.py`, `backend/app/api/v1/endpoints/quiz_sessions.py`

**Interfaces:**
- Consumes: `room_hub` (Task 5), `match_store.is_match_session / is_match_quiz` (Task 4).
- Produces REST `POST /api/v1/rooms` → `201 {"code"}`, `GET /api/v1/rooms/{code}` → `RoomPreview`; WS `/api/v1/ws/rooms/{code}`.
- Produces `app.schemas.multiplayer`: `RoomSettings`, `CreateRoomRequest`, `CreateRoomResponse`, `RoomPreview`, `AuthMessage`, `client_message_adapter` (TypeAdapter over the client message union), `first_error(exc) -> str`.
- Produces in `ws.py`: `authenticate(websocket) -> User | None` (used again by Task 7), constants `CLOSE_UNAUTHORIZED = 4401`, `CLOSE_NOT_FOUND = 4404`.

- [ ] **Step 1: Write the failing tests** — `backend/tests/test_rooms_ws.py`:
```python
import time

import pytest
from sqlalchemy import select
from starlette.websockets import WebSocketDisconnect

from app.db.session import AsyncSessionLocal
from app.models.match import Match, MatchPlayer
from app.services.multiplayer import room_engine, room_hub
from tests.helpers import auth, make_user, recv_until, seed_songs

pytestmark = pytest.mark.usefixtures("db_clean", "stub_catalog", "fast_timers")


def create_room(client, token, **settings):
    body = {"settings": {"source_type": "random", "difficulty": "easy", "question_count": 5, **settings}}
    res = client.post("/api/v1/rooms", json=body, headers=auth(token))
    assert res.status_code == 201, res.text
    return res.json()["code"]


@pytest.fixture
def connect(open_ws):
    return lambda code, token: open_ws(f"/api/v1/ws/rooms/{code}", token)


def correct_answer(run, code):
    async def read():
        room = await room_hub.load_room(code)
        return room.questions[room.round_index]["correct_song_id"]
    return run(read)


def wait_for_clip():
    time.sleep(room_engine.COUNTDOWN_MS / 1000 + 0.05)


def test_private_room_full_match(client, run, connect):
    run(seed_songs)
    a_id, a_tok = run(make_user, "alice")
    b_id, b_tok = run(make_user, "bob")
    code = create_room(client, a_tok)
    assert client.get(f"/api/v1/rooms/{code}", headers=auth(b_tok)).json()["joinable"] is True

    a = connect(code, a_tok)
    assert recv_until(a, "room_state")["host_id"] == a_id
    b = connect(code, b_tok)
    recv_until(b, "room_state")
    recv_until(a, "player_joined", where=lambda m: m["player"]["user_id"] == b_id)

    a.send_json({"type": "start"})
    for ws in (a, b):
        recv_until(ws, "game_starting")
    for i in range(5):
        question = recv_until(a, "round_start")["question"]
        recv_until(b, "round_start")
        right = correct_answer(run, code)
        wrong = next(o["id"] for o in question["options"] if o["id"] != right)
        wait_for_clip()
        a.send_json({"type": "answer", "question_id": question["id"], "selected_song_id": right, "response_time_ms": 900})
        b.send_json({"type": "answer", "question_id": question["id"], "selected_song_id": wrong, "response_time_ms": 900})
        result = recv_until(a, "round_result")
        recv_until(b, "round_result")
        points = {r["user_id"]: r["points"] for r in result["results"]}
        assert result["correct_song_id"] == right and points[a_id] > 0 and points[b_id] == 0

    over = recv_until(a, "game_over")
    recv_until(b, "game_over")
    standings = {s["user_id"]: s for s in over["standings"]}
    assert standings[a_id]["result"] == "win" and standings[a_id]["correct"] == 5
    assert standings[b_id]["result"] == "loss"

    async def stored():
        async with AsyncSessionLocal() as db:
            match = (await db.execute(select(Match))).scalar_one()
            results = dict((await db.execute(select(MatchPlayer.user_id, MatchPlayer.result))).all())
            return match.status.value, {str(k): v.value for k, v in results.items()}
    assert run(stored) == ("finished", {a_id: "win", b_id: "loss"})
    board = client.get("/api/v1/leaderboards?mode=multiplayer", headers=auth(a_tok)).json()
    assert board["my_rank"] == 1 and board["my_points"] == standings[a_id]["score"]


def test_match_quiz_and_sessions_are_protected(client, run, connect):
    run(seed_songs)
    _, a_tok = run(make_user, "alice")
    _, b_tok = run(make_user, "bob")
    code = create_room(client, a_tok)
    a, b = connect(code, a_tok), connect(code, b_tok)
    recv_until(b, "room_state")
    a.send_json({"type": "start"})
    recv_until(a, "round_start")

    async def ids():
        async with AsyncSessionLocal() as db:
            match = (await db.execute(select(Match))).scalar_one()
            session_id = (await db.execute(select(MatchPlayer.session_id))).scalars().first()
            return str(match.quiz_id), str(session_id)
    quiz_id, session_id = run(ids)
    assert client.get(f"/api/v1/quizzes/{quiz_id}", headers=auth(a_tok)).status_code == 404
    assert client.post(f"/api/v1/quizzes/{quiz_id}/sessions", headers=auth(a_tok)).status_code == 404
    body = {"question_id": quiz_id, "selected_song_id": None, "response_time_ms": 100}
    assert client.post(f"/api/v1/quiz-sessions/{session_id}/answers", json=body, headers=auth(a_tok)).status_code == 403
    assert client.post(f"/api/v1/quiz-sessions/{session_id}/complete", headers=auth(a_tok)).status_code == 403


def test_invalid_settings_rejected(client, run, connect):
    _, a_tok = run(make_user, "alice")
    bad = {"settings": {"source_type": "artist", "difficulty": "easy", "question_count": 5}}
    assert client.post("/api/v1/rooms", json=bad, headers=auth(a_tok)).status_code == 422
    code = create_room(client, a_tok)
    a = connect(code, a_tok)
    recv_until(a, "room_state")
    a.send_json({"type": "update_settings", "settings": bad["settings"]})
    assert recv_until(a, "error")["code"] == "invalid_message"
    a.send_json({"type": "update_settings", "settings": {"source_type": "genre", "difficulty": "hard",
                                                         "question_count": 7, "genre_names": ["Rock"]}})
    assert recv_until(a, "settings_changed")["settings"]["genre_names"] == ["Rock"]


def test_lowercase_code_joins(client, run, connect):
    _, a_tok = run(make_user, "alice")
    code = create_room(client, a_tok)
    a = connect(code.lower(), a_tok)
    assert recv_until(a, "room_state")["code"] == code
    assert client.get(f"/api/v1/rooms/{code.lower()}", headers=auth(a_tok)).json()["exists"] is True


def test_bad_token_and_unknown_room_close_the_socket(client, run, connect):
    _, a_tok = run(make_user, "alice")
    code = create_room(client, a_tok)
    ws = connect(code, "not-a-jwt")
    with pytest.raises(WebSocketDisconnect) as closed:
        ws.receive_json()
    assert closed.value.code == 4401
    ws = connect("ZZZZZZ", a_tok)
    assert ws.receive_json()["code"] == "room_not_found"
    with pytest.raises(WebSocketDisconnect) as closed:
        ws.receive_json()
    assert closed.value.code == 4404


def test_room_full_closes_newcomer(client, run, connect):
    _, a_tok = run(make_user, "alice")
    _, b_tok = run(make_user, "bob")
    _, c_tok = run(make_user, "cara")
    res = client.post("/api/v1/rooms", headers=auth(a_tok), json={
        "settings": {"source_type": "random", "difficulty": "easy", "question_count": 5}, "max_players": 2})
    code = res.json()["code"]
    a, b = connect(code, a_tok), connect(code, b_tok)
    recv_until(b, "room_state")
    c = connect(code, c_tok)
    assert recv_until(c, "error")["code"] == "room_full"
    with pytest.raises(WebSocketDisconnect):
        c.receive_json()
    assert client.get(f"/api/v1/rooms/{code}", headers=auth(c_tok)).json()["joinable"] is False


def test_second_tab_takes_over(client, run, connect):
    _, a_tok = run(make_user, "alice")
    code = create_room(client, a_tok)
    first = connect(code, a_tok)
    recv_until(first, "room_state")
    second = connect(code, a_tok)
    recv_until(second, "room_state")
    assert recv_until(first, "error")["code"] == "opened_elsewhere"


def test_reconnect_mid_round(client, run, connect):
    run(seed_songs)
    a_id, a_tok = run(make_user, "alice")
    b_id, b_tok = run(make_user, "bob")
    code = create_room(client, a_tok)
    a, b = connect(code, a_tok), connect(code, b_tok)
    recv_until(b, "room_state")
    a.send_json({"type": "start"})
    question = recv_until(b, "round_start")["question"]
    b.close()
    left = recv_until(a, "player_left", where=lambda m: m["user_id"] == b_id)
    assert left["temporary"] is True
    b = connect(code, b_tok)
    snap = recv_until(b, "room_state")
    assert snap["stage"] in ("countdown", "playing") and snap["round"]["question"]["id"] == question["id"]
    wait_for_clip()
    b.send_json({"type": "answer", "question_id": question["id"], "selected_song_id": correct_answer(run, code),
                 "response_time_ms": 500})
    recv_until(a, "player_answered", where=lambda m: m["user_id"] == b_id)
```

- [ ] **Step 2: Run to verify it fails**

Run: `docker compose exec backend pytest tests/test_rooms_ws.py -q`
Expected: FAIL — `POST /api/v1/rooms` returns 404 (first assertion in `create_room`).

- [ ] **Step 3: Write the schemas** — `backend/app/schemas/multiplayer.py`:
```python
import uuid
from typing import Annotated, Literal, Union

from pydantic import BaseModel, Field, TypeAdapter, ValidationError, model_validator

from app.schemas.quiz import GenreName, ProviderArtistId, QuizDifficultyLiteral


class RoomSettings(BaseModel):
    """What a private room plays. Always Classic rules."""

    source_type: Literal["random", "artist", "genre", "playlist", "pack"]
    difficulty: QuizDifficultyLiteral = "mixed"
    question_count: int = Field(default=10, ge=5, le=20)  # packs use their own count
    provider_artist_ids: list[ProviderArtistId] = Field(default_factory=list, max_length=5)
    genre_names: list[GenreName] = Field(default_factory=list, max_length=5)
    playlist_ids: list[uuid.UUID] = Field(default_factory=list, max_length=5)
    pack_id: uuid.UUID | None = None

    @model_validator(mode="after")
    def _source_has_its_ids(self) -> "RoomSettings":
        needs = {
            "artist": ("provider_artist_ids", self.provider_artist_ids),
            "genre": ("genre_names", self.genre_names),
            "playlist": ("playlist_ids", self.playlist_ids),
            "pack": ("pack_id", self.pack_id),
        }
        if self.source_type in needs and not needs[self.source_type][1]:
            raise ValueError(f"a {self.source_type} room needs {needs[self.source_type][0]}")
        return self


class CreateRoomRequest(BaseModel):
    settings: RoomSettings
    max_players: int = Field(default=8, ge=2, le=8)


class CreateRoomResponse(BaseModel):
    code: str


class RoomPreview(BaseModel):
    exists: bool
    kind: str | None = None
    player_count: int = 0
    max_players: int | None = None
    settings: dict | None = None
    stage: str | None = None
    joinable: bool = False


class AuthMessage(BaseModel):
    type: Literal["auth"]
    token: str


class UpdateSettingsMessage(BaseModel):
    type: Literal["update_settings"]
    settings: RoomSettings


class StartMessage(BaseModel):
    type: Literal["start"]


class AnswerMessage(BaseModel):
    type: Literal["answer"]
    question_id: uuid.UUID
    selected_song_id: uuid.UUID | None = None
    response_time_ms: int | None = Field(default=None, ge=0, le=120_000)


class PlayAgainMessage(BaseModel):
    type: Literal["play_again"]


class LeaveMessage(BaseModel):
    type: Literal["leave"]


ClientMessage = Annotated[
    Union[UpdateSettingsMessage, StartMessage, AnswerMessage, PlayAgainMessage, LeaveMessage],
    Field(discriminator="type"),
]
client_message_adapter: TypeAdapter[ClientMessage] = TypeAdapter(ClientMessage)


def first_error(exc: ValidationError) -> str:
    err = exc.errors()[0]
    where = ".".join(str(part) for part in err["loc"])
    return f"{where}: {err['msg']}" if where else err["msg"]
```

- [ ] **Step 4: Write the REST endpoints** — `backend/app/api/v1/endpoints/rooms.py`:
```python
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
```

- [ ] **Step 5: Write the room socket** — `backend/app/api/v1/endpoints/ws.py`:
```python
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
from app.services.multiplayer import room_hub

router = APIRouter()

AUTH_TIMEOUT_S = 5
CLOSE_UNAUTHORIZED = 4401
CLOSE_NOT_FOUND = 4404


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
```

- [ ] **Step 6: Register routers** — in `backend/app/api/v1/router.py` add `rooms` and `ws` to the endpoint imports and append:
```python
api_router.include_router(rooms.router, prefix="/rooms", tags=["multiplayer"])
api_router.include_router(ws.router, tags=["multiplayer"])
```

- [ ] **Step 7: Protect match quizzes and sessions**

`backend/app/api/v1/endpoints/quizzes.py` — add `from app.services.multiplayer import match_store`, then in `get_quiz` before loading:
```python
    if await match_store.is_match_quiz(db, quiz_id):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Quiz not found")
```
and at the top of `start_quiz_session`'s body:
```python
    if await match_store.is_match_quiz(db, quiz_id):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Quiz not found")
```

`backend/app/api/v1/endpoints/quiz_sessions.py` — add `from app.services.multiplayer import match_store` and this helper, and call `await _refuse_match_session(db, session_id)` first in both `submit_answer` and `complete_session`:
```python
async def _refuse_match_session(db: AsyncSession, session_id: uuid.UUID) -> None:
    # multiplayer answers only arrive through the room socket, where the
    # response time is checked against the server's clock
    if await match_store.is_match_session(db, session_id):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN, detail="Multiplayer answers go through the room connection"
        )
```

- [ ] **Step 8: Add `multiplayer` to the leaderboard modes** — in `backend/app/api/v1/endpoints/leaderboards.py`, extend `LeaderboardMode`:
```python
    # game modes
    "classic", "speed", "progressive", "artist_guess", "album_guess", "streak", "lives",
    # live matches (1v1 and rooms)
    "multiplayer",
```

- [ ] **Step 9: Run tests**

Run: `docker compose exec backend pytest -q`
Expected: all pass.

- [ ] **Step 10: Commit**
```bash
git add backend/app backend/tests/test_rooms_ws.py
git commit -m "Add room REST and WebSocket endpoints; hide match quizzes from REST"
```

---

### Task 7: Quick match

**Files:**
- Create: `backend/app/services/multiplayer/matchmaking.py`, `backend/tests/test_quick_match.py`
- Modify: `backend/app/api/v1/endpoints/ws.py`

**Interfaces:**
- Consumes: `room_hub.create_room / save_room / ensure_driver / now_ms / RELEASE_SCRIPT`, `room_engine.invite / QUICK_SETTINGS`, `ws.authenticate / close_quietly / run_until_first_done`.
- Produces: `matchmaking.enqueue_or_match(user_id, name) -> str | None`, `matchmaking.leave_queue(user_id, name)`, `matchmaking.user_channel(user_id)`, `QUEUE_KEY = "mm:quick"`; WS `/api/v1/ws/quick-match` sending `queued` (once the player is in the queue), then `matched {room_code, opponent: {id, name}}`.

- [ ] **Step 1: Write the failing tests** — `backend/tests/test_quick_match.py`:
```python
import time

import pytest

from app.core.redis_client import redis_client
from app.services.multiplayer import matchmaking
from tests.helpers import make_user, recv_until, seed_songs

pytestmark = pytest.mark.usefixtures("db_clean", "stub_catalog", "fast_timers")


@pytest.fixture
def queue(open_ws):
    def join_queue(token):
        ws = open_ws("/api/v1/ws/quick-match", token)
        assert ws.receive_json()["type"] == "queued"  # sent once the player is in the queue
        return ws
    return join_queue


def queue_length(run):
    return run(redis_client.llen, matchmaking.QUEUE_KEY)


def test_two_players_are_matched_and_the_game_starts(client, run, queue, open_ws):
    run(seed_songs)
    a_id, a_tok = run(make_user, "alice")
    b_id, b_tok = run(make_user, "bob")
    a = queue(a_tok)
    b = queue(b_tok)
    ma, mb = a.receive_json(), b.receive_json()
    assert ma["type"] == mb["type"] == "matched" and ma["room_code"] == mb["room_code"]
    assert ma["opponent"] == {"id": b_id, "name": "bob"} and mb["opponent"] == {"id": a_id, "name": "alice"}
    assert queue_length(run) == 0

    rooms = [open_ws(f"/api/v1/ws/rooms/{ma['room_code']}", tok) for tok in (a_tok, b_tok)]
    for ws in rooms:
        assert recv_until(ws, "room_state")["kind"] == "quick"
        assert recv_until(ws, "game_starting")["question_count"] == 10
        recv_until(ws, "round_start")


def test_same_player_twice_is_not_matched_with_themselves(client, run, queue):
    _, a_tok = run(make_user, "alice")
    queue(a_tok)
    queue(a_tok)
    assert queue_length(run) == 1


def test_leaving_the_queue_removes_the_entry(client, run, queue):
    _, a_tok = run(make_user, "alice")
    queue(a_tok).close()
    deadline = time.time() + 2
    while queue_length(run) and time.time() < deadline:
        time.sleep(0.02)
    assert queue_length(run) == 0
```

- [ ] **Step 2: Run to verify it fails**

Run: `docker compose exec backend pytest tests/test_quick_match.py -q`
Expected: FAIL — `ImportError: cannot import name 'matchmaking'`

- [ ] **Step 3: Write matchmaking** — `backend/app/services/multiplayer/matchmaking.py`:
```python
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
```

- [ ] **Step 4: Add the quick-match socket** — append to `backend/app/api/v1/endpoints/ws.py` (and add `matchmaking` to the `from app.services.multiplayer import ...` line):
```python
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
```

- [ ] **Step 5: Run tests**

Run: `docker compose exec backend pytest -q`
Expected: all pass.

- [ ] **Step 6: Commit**
```bash
git add backend/app backend/tests/test_quick_match.py
git commit -m "Add quick-match 1v1 queue and socket"
```

---

### Task 8: Multiplayer stats and history

**Files:**
- Modify: `backend/app/schemas/user.py`, `backend/app/services/stats_service.py`
- Create: `backend/tests/test_multiplayer_stats.py`

**Interfaces:**
- Consumes: `MatchPlayer`, `MatchResult` (Task 2), `match_store` (Task 4).
- Produces: `UserStats.multiplayer: MultiplayerStats{games, wins, losses, draws, win_rate}`; `QuizHistoryItem.match: MatchTag{placement, player_count} | None`.

- [ ] **Step 1: Write the failing test** — `backend/tests/test_multiplayer_stats.py`:
```python
import pytest

from app.db.session import AsyncSessionLocal
from app.services.multiplayer import match_store
from tests.helpers import auth, make_user, seed_songs

pytestmark = pytest.mark.usefixtures("db_clean", "stub_catalog")
SETTINGS = {"source_type": "random", "difficulty": "easy", "question_count": 5}


async def _two_matches():
    await seed_songs()
    a, a_tok = await make_user("ann")
    b, _ = await make_user("ben")
    c, _ = await make_user("cat")
    async with AsyncSessionLocal() as db:
        for players, results in (([a, b], ["win", "loss"]), ([a, b, c], ["draw", "draw", "loss"])):
            match_id, _, sessions = await match_store.generate_match(db, "ABC234", "private", a, SETTINGS, players)
            await match_store.finish_match(db, match_id, [
                {"user_id": uid, "session_id": sessions[uid], "placement": 1 if r != "loss" else 3,
                 "result": r, "left_early": False}
                for uid, r in zip(players, results)
            ])
    return a_tok


def test_stats_and_history_show_matches(client, run):
    token = run(_two_matches)
    stats = client.get("/api/v1/users/me/stats", headers=auth(token)).json()
    assert stats["multiplayer"] == {"games": 2, "wins": 1, "losses": 0, "draws": 1, "win_rate": 0.5}
    history = client.get("/api/v1/users/me/history", headers=auth(token)).json()
    assert sorted(h["match"]["player_count"] for h in history) == [2, 3]
    assert all(h["match"]["placement"] == 1 for h in history)


def test_new_player_has_empty_multiplayer_stats(client, run):
    _, token = run(make_user, "zed")
    stats = client.get("/api/v1/users/me/stats", headers=auth(token)).json()
    assert stats["multiplayer"] == {"games": 0, "wins": 0, "losses": 0, "draws": 0, "win_rate": 0.0}
```

- [ ] **Step 2: Run to verify it fails**

Run: `docker compose exec backend pytest tests/test_multiplayer_stats.py -q`
Expected: FAIL — `KeyError: 'multiplayer'`

- [ ] **Step 3: Extend the schemas** — in `backend/app/schemas/user.py` add before `UserStats`:
```python
class MultiplayerStats(BaseModel):
    games: int
    wins: int
    losses: int
    draws: int
    win_rate: float  # 0.0-1.0


class MatchTag(BaseModel):
    placement: int | None
    player_count: int
```
add to `UserStats`:
```python
    multiplayer: MultiplayerStats
```
and to `QuizHistoryItem`:
```python
    match: MatchTag | None = None  # set for multiplayer games
```

- [ ] **Step 4: Fill them in** — in `backend/app/services/stats_service.py`:

Imports: `from app.models.match import MatchPlayer, MatchResult` and add `MatchTag, MultiplayerStats` to the `app.schemas.user` import.

In `get_user_stats`, before the `return`:
```python
    results = dict(
        (
            await db.execute(
                select(MatchPlayer.result, func.count(MatchPlayer.id))
                .where(MatchPlayer.user_id == user_id, MatchPlayer.result.is_not(None))
                .group_by(MatchPlayer.result)
            )
        ).all()
    )
    games = sum(results.values())
    wins = results.get(MatchResult.win, 0)
```
and pass to `UserStats(...)`:
```python
        multiplayer=MultiplayerStats(
            games=games,
            wins=wins,
            losses=results.get(MatchResult.loss, 0),
            draws=results.get(MatchResult.draw, 0),
            win_rate=wins / games if games else 0.0,
        ),
```

Replace `get_quiz_history`'s query and return:
```python
    rows = (
        await db.execute(
            select(QuizSession, Quiz, MatchPlayer)
            .join(Quiz, Quiz.id == QuizSession.quiz_id)
            .outerjoin(MatchPlayer, MatchPlayer.session_id == QuizSession.id)
            .where(QuizSession.user_id == user_id, QuizSession.completed_at.is_not(None))
            .order_by(QuizSession.completed_at.desc())
            .limit(limit)
        )
    ).all()
    match_ids = {mp.match_id for _, _, mp in rows if mp is not None}
    player_counts = dict(
        (
            await db.execute(
                select(MatchPlayer.match_id, func.count(MatchPlayer.id))
                .where(MatchPlayer.match_id.in_(match_ids))
                .group_by(MatchPlayer.match_id)
            )
        ).all()
    ) if match_ids else {}
    return [
        QuizHistoryItem(
            session_id=session.id,
            quiz_name=quiz.name,
            source_type=quiz.source_type.value,
            game_mode=quiz.game_mode.value,
            difficulty=quiz.difficulty.value,
            score=session.score,
            correct_answers=session.correct_answers,
            wrong_answers=session.wrong_answers,
            best_streak=session.best_streak,
            completed_at=session.completed_at,
            match=MatchTag(placement=mp.placement, player_count=player_counts[mp.match_id]) if mp else None,
        )
        for session, quiz, mp in rows
    ]
```

- [ ] **Step 5: Run tests**

Run: `docker compose exec backend pytest -q`
Expected: all pass.

- [ ] **Step 6: Commit**
```bash
git add backend/app/schemas/user.py backend/app/services/stats_service.py backend/tests/test_multiplayer_stats.py
git commit -m "Add multiplayer record to stats and history"
```

---

### Task 9: Live smoke test and docs

**Files:**
- Modify: `docs/API_REFERENCE.md`, `docs/GAMEPLAY_MECHANICS.md`, `docs/MOBILE_STATUS.md`, `docs/WEBSITE_STATUS.md`
- Scratch (not committed): `<scratchpad>/mp_smoke.py`

- [ ] **Step 1: Migrate the dev DB and restart the API**

Run: `cd backend && docker compose exec backend alembic upgrade head && docker compose restart backend && curl -s localhost:8000/api/v1/health`
Expected: `{"status":"ok",...}`

- [ ] **Step 2: Run a real two-player match against the dev server** (real iTunes songs, real timers). Scratch script run inside the container, where the `websockets` package is already installed:
```python
import asyncio, json, uuid
import websockets
from app.core.security import create_access_token
from app.db.session import AsyncSessionLocal
from app.models.user import User
from sqlalchemy import select
import httpx

API = "http://localhost:8000/api/v1"
WS = "ws://localhost:8000/api/v1"

async def user(name):
    async with AsyncSessionLocal() as db:
        u = await db.scalar(select(User).where(User.username == name))
        if u is None:
            u = User(username=name, email=f"{name}@example.com", hashed_password="x"); db.add(u); await db.commit()
        return str(u.id), create_access_token(str(u.id))

async def until(ws, t):
    while True:
        m = json.loads(await ws.recv())
        if m["type"] == t: return m

async def main():
    (a, at), (b, bt) = await user("mp_smoke_a"), await user("mp_smoke_b")
    async with httpx.AsyncClient() as http:
        code = (await http.post(f"{API}/rooms", headers={"Authorization": f"Bearer {at}"},
                json={"settings": {"source_type": "random", "difficulty": "easy", "question_count": 5}})).json()["code"]
    async with websockets.connect(f"{WS}/ws/rooms/{code}") as wa, websockets.connect(f"{WS}/ws/rooms/{code}") as wb:
        await wa.send(json.dumps({"type": "auth", "token": at})); await wb.send(json.dumps({"type": "auth", "token": bt}))
        await until(wa, "room_state"); await until(wb, "room_state")
        await wa.send(json.dumps({"type": "start"}))
        for i in range(5):
            q = (await until(wa, "round_start"))["question"]; await until(wb, "round_start")
            await asyncio.sleep(3.1)
            opt = q["options"][0]["id"]
            await wa.send(json.dumps({"type": "answer", "question_id": q["id"], "selected_song_id": opt, "response_time_ms": 1200}))
            r = await until(wa, "round_result"); await until(wb, "round_result")   # b never answers → miss at 16.5 s
            print("round", i, {x["user_id"][:6]: x["points"] for x in r["results"]})
        over = await until(wa, "game_over")
        print("game over:", [(s["name"], s["score"], s["result"]) for s in over["standings"]])

asyncio.run(main())
```
Run: `docker compose exec -T backend python - < <scratchpad>/mp_smoke.py`
Expected: 5 rounds print (each ~20 s since b never answers), then `game over:` with a result for both players. Then `GET /api/v1/users/me/stats` with a's token shows `multiplayer.games` increased by 1.

- [ ] **Step 3: Update docs**
- `docs/API_REFERENCE.md`: new "Multiplayer — `rooms.py`, `ws.py`" section with `POST /rooms`, `GET /rooms/{code}`, both sockets, the full client/server message tables from spec §4, close codes 4401/4404, error codes (`invalid_message, not_host, not_allowed, not_enough_players, room_full, game_in_progress, not_invited, left_match, opened_elsewhere, room_not_found, round_not_started, round_closed, wrong_question, already_answered, invalid_option, not_in_match, quiz_failed, opponent_left`); `mode=multiplayer` on leaderboards; `multiplayer` in stats; `match` in history; the 403/404 rules for match sessions/quizzes.
- `docs/GAMEPLAY_MECHANICS.md`: new §8 "Multiplayer" — rooms, timers, response-time cap, placement/win/draw/left rules; remove "1v1 Battle / Multiplayer Room" from the "Planned modes" sentence in §6 (Tournament stays).
- `docs/MOBILE_STATUS.md` and `docs/WEBSITE_STATUS.md`: Phase 17 / new W7 row "Multiplayer (1v1 + rooms)" = 🟡 backend done, client pending; change-log row dated 2026-09-29.

- [ ] **Step 4: Full test run and commit**

Run: `docker compose exec backend pytest -q` → all pass.
```bash
git add docs
git commit -m "Document multiplayer API and rules; update status trackers"
```
