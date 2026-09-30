import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from slowapi import _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded
from slowapi.middleware import SlowAPIMiddleware

from app.api.v1.router import api_router
from app.core.config import get_settings
from app.core.rate_limit import limiter
from app.services.multiplayer import room_hub

settings = get_settings()


@asynccontextmanager
async def lifespan(app: FastAPI):
    try:
        await room_hub.abandon_orphaned_matches()
    except Exception:  # never block startup on housekeeping
        logging.getLogger(__name__).exception("Couldn't clean up orphaned multiplayer matches")
    yield


app = FastAPI(title="SongGuessor API", debug=settings.debug, lifespan=lifespan)

app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.add_middleware(SlowAPIMiddleware)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origin_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(api_router, prefix="/api/v1")
