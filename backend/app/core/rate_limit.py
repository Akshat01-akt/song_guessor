"""Redis-backed rate limiting (shared with the REDIS_URL already used for
sessions/streaks — no new config needed). Keyed by client IP; endpoints that
hit an external provider (iTunes/Deezer) or are brute-forceable (auth) opt in
via @limiter.limit(...)."""

from slowapi import Limiter
from slowapi.util import get_remote_address

from app.core.config import get_settings

settings = get_settings()

limiter = Limiter(key_func=get_remote_address, storage_uri=settings.redis_url)
