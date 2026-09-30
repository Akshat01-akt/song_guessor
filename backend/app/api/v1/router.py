from fastapi import APIRouter

from app.api.v1.endpoints import (
    artists,
    auth,
    daily_challenge,
    genres,
    health,
    leaderboards,
    playlists,
    quiz_packs,
    quiz_sessions,
    quizzes,
    rooms,
    users,
    ws,
)

api_router = APIRouter()
api_router.include_router(health.router, tags=["health"])
api_router.include_router(auth.router, prefix="/auth", tags=["auth"])
api_router.include_router(users.router, prefix="/users", tags=["users"])
api_router.include_router(artists.router, prefix="/artists", tags=["artists"])
api_router.include_router(genres.router, prefix="/genres", tags=["genres"])
api_router.include_router(playlists.router, prefix="/playlists", tags=["playlists"])
api_router.include_router(quizzes.router, prefix="/quizzes", tags=["quizzes"])
api_router.include_router(quiz_packs.router, prefix="/quiz-packs", tags=["quiz-packs"])
api_router.include_router(quiz_sessions.router, prefix="/quiz-sessions", tags=["quiz-sessions"])
api_router.include_router(leaderboards.router, prefix="/leaderboards", tags=["leaderboards"])
api_router.include_router(daily_challenge.router, prefix="/daily-challenge", tags=["daily-challenge"])
api_router.include_router(rooms.router, prefix="/rooms", tags=["multiplayer"])
api_router.include_router(ws.router, tags=["multiplayer"])
