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


@pytest.mark.timeout(20)
def test_timers_survive_the_driver_dying(client, run, connect):
    run(seed_songs)
    _, a_tok = run(make_user, "alice")
    _, b_tok = run(make_user, "bob")
    code = create_room(client, a_tok)
    a, b = connect(code, a_tok), connect(code, b_tok)
    recv_until(b, "room_state")
    a.send_json({"type": "start"})
    recv_until(a, "round_start")

    async def kill_drivers():
        for task in list(room_hub._drivers):
            task.cancel()
    run(kill_drivers)
    # nobody answers: only the round timer can produce the result
    assert recv_until(a, "round_result")["index"] == 0
