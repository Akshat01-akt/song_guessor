"""Per-user stats and quiz history for the Profile screen. Only completed
sessions count — abandoned play-throughs are ignored."""

import uuid
from datetime import date, datetime, timedelta, timezone

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.daily_challenge import DailyChallenge
from app.models.match import MatchPlayer, MatchResult
from app.models.quiz import Quiz
from app.models.quiz_session import QuizSession
from app.schemas.user import MatchTag, ModeStats, MultiplayerStats, QuizHistoryItem, UserStats
from app.services import leaderboard_service


def _day_streak(play_dates: list[date], today: date) -> int:
    """Consecutive days with a completed quiz, counting back from today —
    or from yesterday, so the streak isn't shown as broken before the
    player has had a chance to play today."""
    played = set(play_dates)
    day = today if today in played else today - timedelta(days=1)
    streak = 0
    while day in played:
        streak += 1
        day -= timedelta(days=1)
    return streak


# Daily Challenge streak bonus: +25 per consecutive day played, capped at
# 10 days (+250) — docs/GAMEPLAY_MECHANICS.md §7.
DAILY_BONUS_PER_DAY = 25
DAILY_BONUS_MAX_DAYS = 10


def daily_streak_bonus(streak_days: int) -> int:
    return DAILY_BONUS_PER_DAY * min(streak_days, DAILY_BONUS_MAX_DAYS)


async def daily_play_dates(db: AsyncSession, user_id: uuid.UUID) -> list[date]:
    """Challenge dates of every Daily Challenge the user has completed."""
    return list(
        (
            await db.execute(
                select(DailyChallenge.challenge_date)
                .join(QuizSession, QuizSession.quiz_id == DailyChallenge.quiz_id)
                .where(QuizSession.user_id == user_id, QuizSession.completed_at.is_not(None))
            )
        ).scalars().all()
    )


def daily_streak(play_dates: list[date], today: date) -> int:
    return _day_streak(play_dates, today)


async def get_user_stats(db: AsyncSession, user_id: uuid.UUID) -> UserStats:
    completed = (QuizSession.user_id == user_id) & QuizSession.completed_at.is_not(None)
    row = (
        await db.execute(
            select(
                func.count(QuizSession.id),
                func.coalesce(func.sum(QuizSession.score), 0),
                func.coalesce(func.sum(QuizSession.correct_answers), 0),
                func.coalesce(func.sum(QuizSession.wrong_answers), 0),
                func.coalesce(func.max(QuizSession.best_streak), 0),
            ).where(completed)
        )
    ).one()
    games_played, total_score, correct, wrong, best_streak = row

    play_dates = (
        await db.execute(
            select(func.date(func.timezone("UTC", QuizSession.completed_at))).where(completed).distinct()
        )
    ).scalars().all()

    mode_rows = (
        await db.execute(
            select(
                Quiz.game_mode,
                func.count(QuizSession.id),
                func.sum(QuizSession.score),
                func.max(QuizSession.score),
                func.sum(QuizSession.correct_answers),
                func.sum(QuizSession.wrong_answers),
            )
            .join(Quiz, Quiz.id == QuizSession.quiz_id)
            .where(completed)
            .group_by(Quiz.game_mode)
            .order_by(func.count(QuizSession.id).desc())
        )
    ).all()

    global_rank, _ = await leaderboard_service.get_rank(user_id, leaderboard_service.ALL_MODES, "all_time")
    _, weekly_points = await leaderboard_service.get_rank(user_id, leaderboard_service.ALL_MODES, "weekly")

    results = dict(
        (
            await db.execute(
                select(MatchPlayer.result, func.count(MatchPlayer.id))
                .where(MatchPlayer.user_id == user_id, MatchPlayer.result.is_not(None))
                .group_by(MatchPlayer.result)
            )
        ).all()
    )
    games = sum(results.values())
    wins = results.get(MatchResult.win, 0)

    answered = correct + wrong
    return UserStats(
        games_played=games_played,
        total_score=total_score,
        correct_answers=correct,
        wrong_answers=wrong,
        accuracy=correct / answered if answered else 0.0,
        best_streak=best_streak,
        day_streak=_day_streak(list(play_dates), datetime.now(timezone.utc).date()),
        global_rank=global_rank,
        weekly_points=weekly_points,
        tier=leaderboard_service.tier_for_points(total_score),
        modes=[
            ModeStats(
                game_mode=game_mode.value,
                games_played=games,
                total_score=mode_total,
                best_score=mode_best,
                accuracy=mode_correct / (mode_correct + mode_wrong) if mode_correct + mode_wrong else 0.0,
            )
            for game_mode, games, mode_total, mode_best, mode_correct, mode_wrong in mode_rows
        ],
        multiplayer=MultiplayerStats(
            games=games,
            wins=wins,
            losses=results.get(MatchResult.loss, 0),
            draws=results.get(MatchResult.draw, 0),
            win_rate=wins / games if games else 0.0,
        ),
    )


async def get_quiz_history(db: AsyncSession, user_id: uuid.UUID, limit: int) -> list[QuizHistoryItem]:
    rows = (
        await db.execute(
            select(QuizSession, Quiz, MatchPlayer)
            .join(Quiz, Quiz.id == QuizSession.quiz_id)
            .outerjoin(MatchPlayer, MatchPlayer.session_id == QuizSession.id)
            .where(QuizSession.user_id == user_id, QuizSession.completed_at.is_not(None))
            .order_by(QuizSession.completed_at.desc())
            .limit(limit)
        )
    ).all()
    match_ids = {mp.match_id for _, _, mp in rows if mp is not None}
    player_counts = dict(
        (
            await db.execute(
                select(MatchPlayer.match_id, func.count(MatchPlayer.id))
                .where(MatchPlayer.match_id.in_(match_ids))
                .group_by(MatchPlayer.match_id)
            )
        ).all()
    ) if match_ids else {}
    return [
        QuizHistoryItem(
            session_id=session.id,
            quiz_name=quiz.name,
            source_type=quiz.source_type.value,
            game_mode=quiz.game_mode.value,
            difficulty=quiz.difficulty.value,
            score=session.score,
            correct_answers=session.correct_answers,
            wrong_answers=session.wrong_answers,
            best_streak=session.best_streak,
            completed_at=session.completed_at,
            match=MatchTag(placement=mp.placement, player_count=player_counts[mp.match_id]) if mp else None,
        )
        for session, quiz, mp in rows
    ]
