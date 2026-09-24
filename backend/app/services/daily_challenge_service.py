"""Daily Challenge: one shared quiz per UTC day, one attempt per player
(enforced in quiz_service.start_session), a leaderboard of the day's
scores, and a streak bonus for consecutive days — docs/GAMEPLAY_MECHANICS.md §7."""

import uuid
from datetime import date, datetime, time, timedelta, timezone

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.daily_challenge import DailyChallenge
from app.models.quiz import Quiz
from app.models.quiz_session import QuizSession
from app.models.user import User
from app.schemas.daily_challenge import DailyChallengePublic
from app.schemas.leaderboard import LeaderboardEntry, LeaderboardPublic
from app.schemas.quiz import QuizCreateRequest
from app.services import leaderboard_service, quiz_service, stats_service

DAILY_QUESTION_COUNT = 10
DAILY_DIFFICULTY = "mixed"


def _today() -> date:
    return datetime.now(timezone.utc).date()


async def get_or_create_today(db: AsyncSession) -> DailyChallenge:
    today = _today()
    existing = await db.scalar(select(DailyChallenge).where(DailyChallenge.challenge_date == today))
    if existing is not None:
        return existing

    quiz = await quiz_service.generate_quiz(
        db,
        creator_id=None,
        req=QuizCreateRequest(
            source_type="random",
            difficulty=DAILY_DIFFICULTY,
            question_count=DAILY_QUESTION_COUNT,
            name=f"Daily Challenge · {today:%b} {today.day}",
        ),
        source_type="daily",
    )
    daily = DailyChallenge(challenge_date=today, quiz_id=quiz.id)
    db.add(daily)
    try:
        await db.commit()
    except IntegrityError:
        # Another request created today's challenge first — use theirs (the
        # quiz generated here is simply never referenced).
        await db.rollback()
        return await db.scalar(select(DailyChallenge).where(DailyChallenge.challenge_date == today))
    return daily


def _completed_today(quiz_id: uuid.UUID):
    return (QuizSession.quiz_id == quiz_id) & QuizSession.completed_at.is_not(None)


async def get_status(db: AsyncSession, user_id: uuid.UUID) -> DailyChallengePublic:
    daily = await get_or_create_today(db)
    quiz = await db.get(Quiz, daily.quiz_id)

    mine = await db.scalar(
        select(QuizSession).where(QuizSession.user_id == user_id, QuizSession.quiz_id == daily.quiz_id)
    )
    total_players = await db.scalar(select(func.count(QuizSession.id)).where(_completed_today(daily.quiz_id)))

    played = await stats_service.daily_play_dates(db, user_id)
    completed = mine is not None and mine.completed_at is not None
    if completed:
        streak = stats_service.daily_streak(played, daily.challenge_date)
        bonus = stats_service.daily_streak_bonus(streak)
    else:
        # the run through yesterday — what playing today would extend
        streak = stats_service.daily_streak(played, daily.challenge_date - timedelta(days=1))
        bonus = stats_service.daily_streak_bonus(streak + 1)

    my_rank = None
    if completed:
        my_rank = 1 + await db.scalar(
            select(func.count(QuizSession.id)).where(
                _completed_today(daily.quiz_id),
                (QuizSession.score > mine.score)
                | ((QuizSession.score == mine.score) & (QuizSession.completed_at < mine.completed_at)),
            )
        )

    return DailyChallengePublic(
        challenge_date=daily.challenge_date,
        quiz_id=daily.quiz_id,
        question_count=quiz.question_count,
        difficulty=quiz.difficulty.value,
        resets_at=datetime.combine(daily.challenge_date + timedelta(days=1), time.min, tzinfo=timezone.utc),
        status="completed" if completed else ("in_progress" if mine is not None else "available"),
        my_score=mine.score if completed else None,
        my_rank=my_rank,
        total_players=total_players,
        daily_streak=streak,
        streak_bonus=bonus,
    )


async def get_leaderboard(db: AsyncSession, user_id: uuid.UUID, limit: int) -> LeaderboardPublic:
    """Today's completed attempts, highest score first (ties: who finished first)."""
    daily = await get_or_create_today(db)
    rows = (
        await db.execute(
            select(QuizSession, User)
            .join(User, User.id == QuizSession.user_id)
            .where(_completed_today(daily.quiz_id))
            .order_by(QuizSession.score.desc(), QuizSession.completed_at)
        )
    ).all()

    lifetime = await leaderboard_service.all_time_points([u.id for _, u in rows] + [user_id])
    entries = [
        LeaderboardEntry(
            rank=i + 1,
            user_id=user.id,
            username=user.username,
            avatar_url=user.avatar_url,
            points=session.score,
            tier=leaderboard_service.tier_for_points(lifetime[user.id]).name,
        )
        for i, (session, user) in enumerate(rows)
    ]
    me = next((e for e in entries if e.user_id == user_id), None)
    return LeaderboardPublic(
        mode="daily",
        period=daily.challenge_date.isoformat(),
        total_players=len(entries),
        entries=entries[:limit],
        my_rank=me.rank if me else None,
        my_points=me.points if me else 0,
        my_tier=leaderboard_service.tier_for_points(lifetime[user_id]).name,
    )
