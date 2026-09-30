"""Test setup: a separate Postgres database and Redis db, one TestClient (so
one event loop) for the whole run, and fixtures that seed data through it.

Run inside the backend container: docker compose exec backend pytest"""

import asyncio
import contextlib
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
