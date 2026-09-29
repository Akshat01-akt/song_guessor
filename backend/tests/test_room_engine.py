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
    assert snap["round"]["answer_window_ms"] == E.ANSWER_WINDOW_MS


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


# --- final review fixes ------------------------------------------------------

def test_room_with_only_leavers_left_closes():
    room = started()
    send(room, "a", {"type": "leave"}, clip(room) + 1)  # b wins
    apply(room, {"type": "disconnect", "user_id": "b", "conn_id": "c-b"}, clip(room) + 2)
    _, effects = tick(room, clip(room) + 2 + E.RECONNECT_GRACE_MS)
    assert DeleteRoom() in effects and room.stage == "closed"


def test_starting_times_out_back_to_lobby():
    room = mk_room()
    join(room, "a"); join(room, "b")
    send(room, "a", {"type": "start"}, 100)
    assert E.next_deadline(room) == 100 + E.STARTING_TIMEOUT_MS
    outs, _ = tick(room, 100 + E.STARTING_TIMEOUT_MS)
    assert room.stage == "lobby" and room.deadline is None
    assert [o.to for o in outs if o.msg["type"] == "error"] == ["c-a"]
    _, effects = apply(room, {"type": "quiz_ready", "match_id": "late", "questions": questions(1),
                              "sessions": {"a": "s-a", "b": "s-b"}}, 100 + E.STARTING_TIMEOUT_MS + 5)
    assert effects == [AbandonMatch("late")]
