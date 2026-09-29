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
