"""Curated quiz packs for the Play tab."""

import uuid

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.quiz import Quiz
from app.models.quiz_pack import QuizPack
from app.models.quiz_session import QuizSession
from app.schemas.quiz import QuizCreateRequest
from app.schemas.quiz_pack import QuizPackPublic
from app.services import quiz_service


async def list_packs(db: AsyncSession, user_id: uuid.UUID) -> list[QuizPackPublic]:
    packs = (
        await db.execute(select(QuizPack).where(QuizPack.is_active).order_by(QuizPack.sort_order))
    ).scalars().all()

    records = (
        await db.execute(
            select(Quiz.pack_id, func.count(QuizSession.id), func.max(QuizSession.score))
            .join(Quiz, Quiz.id == QuizSession.quiz_id)
            .where(
                QuizSession.user_id == user_id,
                QuizSession.completed_at.is_not(None),
                Quiz.pack_id.is_not(None),
            )
            .group_by(Quiz.pack_id)
        )
    ).all()
    record_by_pack = {pack_id: (plays, best) for pack_id, plays, best in records}

    return [
        QuizPackPublic(
            id=p.id,
            title=p.title,
            difficulty=p.difficulty.value,
            question_count=p.question_count,
            icon=p.icon,
            accent_color=p.accent_color,
            times_played=record_by_pack.get(p.id, (0, None))[0],
            best_score=record_by_pack.get(p.id, (0, None))[1],
        )
        for p in packs
    ]


async def generate_pack_quiz(db: AsyncSession, user_id: uuid.UUID, pack_id: uuid.UUID) -> Quiz:
    pack = await db.get(QuizPack, pack_id)
    if pack is None or not pack.is_active:
        raise quiz_service.QuizError("Quiz pack not found")

    # A pack's pool is built exactly like a genre quiz's (iTunes term search);
    # generate_quiz stamps the result as source_type "pack" via pack_id.
    req = QuizCreateRequest(
        source_type="genre",
        difficulty=pack.difficulty.value,
        question_count=pack.question_count,
        name=pack.title,
        genre_names=pack.search_terms,
    )
    return await quiz_service.generate_quiz(db, user_id, req, pack_id=pack.id)
