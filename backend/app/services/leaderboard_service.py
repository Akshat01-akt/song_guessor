"""Redis sorted-set leaderboards, one per (mode, period) bucket, plus the
rank tiers derived from a player's all-time points.

Keys: leaderboard:<mode>:<bucket>
  mode   — "all", a quiz source type ("artist", "pack", ...) or a game
           mode ("speed", "streak", ...) — the two sets of names don't overlap
  bucket — "all_time", "week:2026-W39" (ISO week, UTC), "month:2026-09" (UTC)

Postgres stays the source of truth: every completed session is added here
as it completes, and `rebuild_from_db` regenerates every key from
quiz_sessions if Redis is ever flushed."""

import uuid
from datetime import datetime, timezone
from typing import Literal

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.redis_client import redis_client
from app.models.match import MatchPlayer
from app.models.quiz import Quiz
from app.models.quiz_session import QuizSession
from app.models.user import User
from app.schemas.leaderboard import LeaderboardEntry, LeaderboardPublic, TierInfo

Period = Literal["all_time", "weekly", "monthly"]
ALL_MODES = "all"

# Weekly/monthly boards are only ever read for the current period — expire
# old ones instead of keeping them forever.
_PERIOD_TTL_SECONDS = {"weekly": 60 * 60 * 24 * 21, "monthly": 60 * 60 * 24 * 70}

# (name, min all-time points), ascending. A 10-question medium quiz is worth
# roughly 1,000-2,500 points, so Silver comes after a handful of games and
# Legend takes sustained play.
TIERS = [
    ("bronze", 0),
    ("silver", 5_000),
    ("gold", 20_000),
    ("platinum", 50_000),
    ("diamond", 100_000),
    ("legend", 250_000),
]


def tier_for_points(points: int) -> TierInfo:
    index = max(i for i, (_, minimum) in enumerate(TIERS) if points >= minimum)
    name, minimum = TIERS[index]
    next_name, next_min = TIERS[index + 1] if index + 1 < len(TIERS) else (None, None)
    return TierInfo(name=name, min_points=minimum, next_name=next_name, next_min_points=next_min)


def _bucket(period: Period, at: datetime) -> str:
    if period == "weekly":
        year, week, _ = at.isocalendar()
        return f"week:{year}-W{week:02d}"
    if period == "monthly":
        return f"month:{at:%Y-%m}"
    return "all_time"


def _key(mode: str, period: Period, at: datetime) -> str:
    return f"leaderboard:{mode}:{_bucket(period, at)}"


async def record_session(user_id: uuid.UUID, modes: list[str], score: int, completed_at: datetime) -> None:
    """Adds a completed session's score to every board it counts toward:
    the all-modes board plus one per entry in [modes]."""
    pipe = redis_client.pipeline()
    for mode in (ALL_MODES, *modes):
        for period in ("all_time", "weekly", "monthly"):
            key = _key(mode, period, completed_at)
            pipe.zincrby(key, score, str(user_id))
            if period in _PERIOD_TTL_SECONDS:
                pipe.expire(key, _PERIOD_TTL_SECONDS[period])
    await pipe.execute()


async def all_time_points(user_ids: list[uuid.UUID]) -> dict[uuid.UUID, int]:
    if not user_ids:
        return {}
    key = _key(ALL_MODES, "all_time", datetime.now(timezone.utc))
    scores = await redis_client.zmscore(key, [str(u) for u in user_ids])
    return {u: int(s or 0) for u, s in zip(user_ids, scores)}


async def get_rank(user_id: uuid.UUID, mode: str, period: Period) -> tuple[int | None, int]:
    """(1-based rank or None if unranked, points) on one board."""
    key = _key(mode, period, datetime.now(timezone.utc))
    pipe = redis_client.pipeline()
    pipe.zrevrank(key, str(user_id))
    pipe.zscore(key, str(user_id))
    rank, score = await pipe.execute()
    return (rank + 1 if rank is not None else None), int(score or 0)


async def get_leaderboard(
    db: AsyncSession, user_id: uuid.UUID, mode: str, period: Period, limit: int
) -> LeaderboardPublic:
    key = _key(mode, period, datetime.now(timezone.utc))
    top = await redis_client.zrevrange(key, 0, limit - 1, withscores=True)
    top_ids = [uuid.UUID(member) for member, _ in top]

    users = (await db.execute(select(User).where(User.id.in_(top_ids)))).scalars().all()
    users_by_id = {u.id: u for u in users}
    lifetime = await all_time_points(top_ids + [user_id])

    entries = [
        LeaderboardEntry(
            rank=i + 1,
            user_id=uid,
            username=users_by_id[uid].username,
            avatar_url=users_by_id[uid].avatar_url,
            points=int(score),
            tier=tier_for_points(lifetime[uid]).name,
        )
        for i, (uid, (_, score)) in enumerate(zip(top_ids, top))
        if uid in users_by_id  # skip members whose user row was deleted
    ]

    my_rank, my_points = await get_rank(user_id, mode, period)
    return LeaderboardPublic(
        mode=mode,
        period=period,
        total_players=await redis_client.zcard(key),
        entries=entries,
        my_rank=my_rank,
        my_points=my_points,
        my_tier=tier_for_points(lifetime[user_id]).name,
    )


async def rebuild_from_db(db: AsyncSession) -> int:
    """Wipes every leaderboard key and replays all completed sessions into
    Redis. Returns the number of sessions replayed."""
    async for key in redis_client.scan_iter(match="leaderboard:*"):
        await redis_client.delete(key)

    rows = (
        await db.execute(
            select(
                QuizSession.user_id, Quiz.source_type, Quiz.game_mode, QuizSession.score,
                QuizSession.completed_at, MatchPlayer.id,
            )
            .join(Quiz, Quiz.id == QuizSession.quiz_id)
            .outerjoin(MatchPlayer, MatchPlayer.session_id == QuizSession.id)
            .where(QuizSession.completed_at.is_not(None))
        )
    ).all()
    for user_id, source_type, game_mode, score, completed_at, match_player_id in rows:
        modes = [source_type.value, game_mode.value]
        if match_player_id is not None:
            modes.append("multiplayer")
        await record_session(user_id, modes, score, completed_at)
    return len(rows)
