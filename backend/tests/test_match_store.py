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


async def _orphans():
    from app.services.multiplayer import room_hub

    await seed_songs()
    a, _ = await make_user("ann")
    b, _ = await make_user("ben")
    async with AsyncSessionLocal() as db:
        orphan, _, _ = await match_store.generate_match(db, "GONE22", "private", a, SETTINGS, [a, b])
    live_room = await room_hub.create_room("private", a, 8, SETTINGS)
    async with AsyncSessionLocal() as db:
        live, _, _ = await match_store.generate_match(db, live_room.code, "private", a, SETTINGS, [a, b])
    live_room.match_id = live
    await room_hub.save_room(live_room)

    await room_hub.abandon_orphaned_matches()
    async with AsyncSessionLocal() as db:
        return {str(m.id): m.status.value for m in (await db.execute(select(Match))).scalars()}, orphan, live


def test_orphaned_matches_are_abandoned(run):
    statuses, orphan, live = run(_orphans)
    assert statuses == {orphan: "abandoned", live: "in_progress"}
