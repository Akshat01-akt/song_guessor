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
