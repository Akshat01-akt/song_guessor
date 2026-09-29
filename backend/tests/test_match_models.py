import uuid

from app.db.session import AsyncSessionLocal
from app.models.match import Match, MatchPlayer, MatchStatus
from app.models.quiz import Quiz
from app.models.quiz_session import QuizSession
from tests.helpers import make_user


async def _create_match() -> tuple[str, str]:
    user_id, _ = await make_user("m1")
    async with AsyncSessionLocal() as db:
        quiz = Quiz(source_type="random", difficulty="easy", question_count=1)
        db.add(quiz)
        await db.flush()
        session = QuizSession(user_id=uuid.UUID(user_id), quiz_id=quiz.id)
        match = Match(room_code="ABC234", kind="private", quiz_id=quiz.id)
        db.add_all([session, match])
        await db.flush()
        db.add(MatchPlayer(match_id=match.id, user_id=session.user_id, session_id=session.id))
        await db.commit()
        return str(match.id), match.status.value


def test_match_row_defaults(run, db_clean):
    _, status = run(_create_match)
    assert status == MatchStatus.in_progress.value
