"""Regenerates every Redis leaderboard from completed quiz sessions in
Postgres. Run after a Redis flush, or once to backfill sessions completed
before leaderboards existed:

    docker compose exec backend python -m app.scripts.rebuild_leaderboards
"""

import asyncio

from app.db.session import AsyncSessionLocal
from app.services import leaderboard_service


async def main() -> None:
    async with AsyncSessionLocal() as db:
        count = await leaderboard_service.rebuild_from_db(db)
    print(f"Rebuilt leaderboards from {count} completed sessions")


if __name__ == "__main__":
    asyncio.run(main())
