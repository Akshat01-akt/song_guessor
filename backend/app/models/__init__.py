# Import every model here so anything that needs the full schema registered
# on Base.metadata (Alembic autogenerate) can just `import app.models`.
from app.models.artist import Artist  # noqa: F401
from app.models.daily_challenge import DailyChallenge  # noqa: F401
from app.models.match import Match, MatchPlayer  # noqa: F401
from app.models.playlist import Playlist, PlaylistSong  # noqa: F401
from app.models.quiz import Quiz, QuizQuestion  # noqa: F401
from app.models.quiz_pack import QuizPack  # noqa: F401
from app.models.quiz_session import QuizSession, UserAnswer  # noqa: F401
from app.models.song import Song  # noqa: F401
from app.models.user import User  # noqa: F401
