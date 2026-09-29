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
