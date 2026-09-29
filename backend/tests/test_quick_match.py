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
