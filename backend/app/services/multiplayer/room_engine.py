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
# quiz generation that never reports back (e.g. its process restarted)
STARTING_TIMEOUT_MS = 60000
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
            "answer_window_ms": ANSWER_WINDOW_MS,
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
    if all(q.left for q in room.players.values()):  # nobody who could still play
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
        elif stage == "starting":
            _fail_start(room, now, "Couldn't start the game — try again", step)
        elif stage == "reveal":
            if room.round_index + 1 < len(room.questions):
                _start_round(room, now, step)
            else:
                _finish(room, "completed", step)


def _begin_start(room: Room, now: int, step: _Step) -> None:
    for uid in [uid for uid, p in room.players.items() if not p.connected]:
        del room.players[uid]
        step.send({"type": "player_left", "user_id": uid, "temporary": False})
    for p in room.players.values():
        p.left, p.session_id, p.answer = False, None, None
        p.score = p.correct = p.best_streak = 0
    room.stage = "starting"
    room.match_id, room.questions, room.round_index = None, [], -1
    room.clip_started_at = room.game_over = None
    room.deadline = now + STARTING_TIMEOUT_MS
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
        _begin_start(room, now, step)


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
    if room.stage == "starting":
        _fail_start(room, now, e["message"], step)


def _fail_start(room: Room, now: int, message: str, step: _Step) -> None:
    room.stage = "lobby"
    room.deadline = None
    host = room.players.get(room.host_id)
    step.error(host.conn_id if host else None, "quiz_failed", message)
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
    _begin_start(room, now, step)


def _c_play_again(room: Room, p: Player, msg: dict, now: int, step: _Step) -> None:
    if not _host_only(room, p, step):
        return
    if room.kind == "quick" or room.stage != "finished":
        return step.error(p.conn_id, "not_allowed", "Play again is available after a private game")
    for uid in [uid for uid, q in room.players.items() if q.left]:
        del room.players[uid]
    if sum(1 for q in room.players.values() if q.connected) < MIN_PLAYERS:
        return step.error(p.conn_id, "not_enough_players", "Wait for at least one more player")
    _begin_start(room, now, step)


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
