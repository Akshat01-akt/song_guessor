"""Quiz generation and the checkpoint-scoring gameplay loop.
See docs/GAMEPLAY_MECHANICS.md for the spec this implements."""

import random
import uuid
from collections.abc import Sequence
from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.redis_client import redis_client
from app.models.daily_challenge import DailyChallenge
from app.models.quiz import Quiz, QuizQuestion
from app.models.quiz_session import QuizSession, UserAnswer
from app.models.song import Song
from app.schemas.quiz import (
    AnswerResult,
    AnswerSubmitRequest,
    QuizCreateRequest,
    QuizOptionPublic,
    QuizPublic,
    QuizQuestionPublic,
)
from app.services import leaderboard_service, music_catalog_service, stats_service

# Checkpoint tiers are a fixed constant shared by every quiz mode/difficulty —
# docs/GAMEPLAY_MECHANICS.md §1.
CHECKPOINTS_MS = [3000, 5000, 7000, 9000, 12000, 15000]
TIER_MULTIPLIERS = [1.00, 0.85, 0.70, 0.55, 0.40, 0.25]
BASE_POINTS = {"easy": 100, "medium": 150, "hard": 250}
CLIP_OFFSET_MS = {"easy": 0, "medium": 5000, "hard": 12000}
_OFFSET_TO_DIFFICULTY = {v: k for k, v in CLIP_OFFSET_MS.items()}
_MIXED_DIFFICULTIES = ["easy", "medium", "hard"]

# Game modes that score on their own (checkpoints_ms, multipliers) table
# instead of the classic one — docs/GAMEPLAY_MECHANICS.md §6.
MODE_TIERS = {
    # real guess time; the clip plays straight through and 10s is the cutoff
    "speed": ([2000, 4000, 6000, 8000, 10000], [1.50, 1.25, 1.00, 0.75, 0.50]),
    # length of the micro-clip stage the guess was made at
    "progressive": ([500, 1000, 2000, 4000, 8000], [3.00, 2.50, 2.00, 1.50, 1.00]),
}
# Streak mode: flat bonus on top of the answer's points when the streak
# reaches exactly this length.
STREAK_MILESTONE_BONUS = {3: 50, 5: 100, 10: 250, 20: 500}
# Wrong answers (incl. misses) that end the game: 1 for streak, 3 lives.
MAX_WRONG_ANSWERS = {"streak": 1, "lives": 3}
# Streak/lives run until the player is out, capped at this many questions.
ENDLESS_QUESTION_COUNT = 30


class QuizError(Exception):
    """Raised for quiz validation failures; the endpoint layer maps this to
    an HTTP 400/404."""


class QuizForbiddenError(QuizError):
    """Raised when a user acts on a quiz session that isn't theirs."""


class QuizConflictError(QuizError):
    """Raised when a one-attempt quiz (the Daily Challenge) was already played."""


def streak_multiplier(streak: int) -> float:
    if streak >= 10:
        return 2.0
    if streak >= 5:
        return 1.5
    if streak >= 3:
        return 1.2
    if streak >= 2:
        return 1.1
    return 1.0


def _tiers(game_mode: str) -> tuple[list[int], list[float]]:
    return MODE_TIERS.get(game_mode, (CHECKPOINTS_MS, TIER_MULTIPLIERS))


def tier_for_response_time(response_time_ms: int | None, game_mode: str = "classic") -> int | None:
    if response_time_ms is None:
        return None
    for tier, checkpoint in enumerate(_tiers(game_mode)[0], start=1):
        if response_time_ms <= checkpoint:
            return tier
    return None  # missed the mode's last checkpoint


def points_for_answer(
    difficulty: str, tier: int | None, streak_before: int, game_mode: str = "classic"
) -> int:
    if tier is None:
        return 0
    tier_points = round(BASE_POINTS[difficulty] * _tiers(game_mode)[1][tier - 1])
    points = round(tier_points * streak_multiplier(streak_before))
    if game_mode == "streak":
        points += STREAK_MILESTONE_BONUS.get(streak_before + 1, 0)
    return points


def _effective_difficulty(quiz_difficulty: str, clip_start_offset_ms: int) -> str:
    if quiz_difficulty != "mixed":
        return quiz_difficulty
    return _OFFSET_TO_DIFFICULTY.get(clip_start_offset_ms, "medium")


def _pick_distractors(pool: list[Song], correct: Song, difficulty: str, count: int) -> list[Song]:
    candidates = [s for s in pool if s.id != correct.id]

    if difficulty == "hard":
        # same artist, or same genre+era (near-miss) — docs/GAMEPLAY_MECHANICS.md §2
        preferred = [s for s in candidates if correct.artist_id and s.artist_id == correct.artist_id]
        if len(preferred) < count:
            extra = [
                s for s in candidates if s.genre and s.genre == correct.genre and s not in preferred
            ]
            preferred += extra
    elif difficulty == "easy":
        preferred = [
            s for s in candidates if s.artist_id != correct.artist_id and s.genre != correct.genre
        ]
    else:  # medium
        preferred = [
            s for s in candidates if s.genre and s.genre == correct.genre and s.artist_id != correct.artist_id
        ]

    random.shuffle(preferred)
    chosen = preferred[:count]

    if len(chosen) < count:
        remaining = [s for s in candidates if s not in chosen]
        random.shuffle(remaining)
        chosen += remaining[: count - len(chosen)]

    return chosen


def _artist_key(song: Song) -> str | None:
    return song.artist.name.strip().lower() if song.artist else None


def _album_key(song: Song) -> str | None:
    return song.album.strip().lower() if song.album else None


# Guess the Artist / Guess the Album: every option must be a different
# answer, so options are picked one song per distinct artist/album.
# (key, near-miss test used to make medium/hard options more confusable)
_DISTINCT_OPTION_MODES = {
    "artist_guess": (_artist_key, lambda s, correct: s.genre is not None and s.genre == correct.genre),
    "album_guess": (_album_key, lambda s, correct: _artist_key(s) == _artist_key(correct)),
}


def _pick_distinct_distractors(pool: list[Song], correct: Song, game_mode: str, difficulty: str, count: int) -> list[Song]:
    key, is_near_miss = _DISTINCT_OPTION_MODES[game_mode]
    by_value: dict[str, list[Song]] = {}
    for song in pool:
        value = key(song)
        if value is not None and value != key(correct):
            by_value.setdefault(value, []).append(song)

    groups = list(by_value.values())
    random.shuffle(groups)
    if difficulty != "easy":
        groups.sort(key=lambda g: not any(is_near_miss(s, correct) for s in g))
    return [
        next((s for s in g if difficulty == "easy" or is_near_miss(s, correct)), g[0])
        for g in groups[:count]
    ]


async def _build_pool(db: AsyncSession, req: QuizCreateRequest, question_count: int) -> list[Song]:
    pool: list[Song] = []
    per_source_limit = max(question_count * 4, 25)

    for provider_artist_id in req.provider_artist_ids:
        pool += await music_catalog_service.import_artist_songs(db, provider_artist_id, per_source_limit)

    for genre_name in req.genre_names:
        pool += await music_catalog_service.import_genre_songs(db, genre_name, per_source_limit)

    for playlist_id in req.playlist_ids:
        pool += await music_catalog_service.get_playlist_songs(db, playlist_id)

    if req.source_type == "random" or not pool:
        pool += await music_catalog_service.import_random_songs(db, per_source_limit)

    return pool


async def generate_quiz(
    db: AsyncSession,
    creator_id: uuid.UUID | None,
    req: QuizCreateRequest,
    pack_id: uuid.UUID | None = None,
    source_type: str | None = None,
) -> Quiz:
    """[source_type] overrides req.source_type for system quizzes whose pool
    is built like another source's (the Daily Challenge is a random pool
    stored as "daily"); [pack_id] implies source_type "pack"."""
    if req.source_type == "artist" and not req.provider_artist_ids:
        raise QuizError("Artist quiz needs at least one provider_artist_id")
    if req.source_type == "genre" and not req.genre_names:
        raise QuizError("Genre quiz needs at least one genre_name")
    if req.source_type == "playlist" and not req.playlist_ids:
        raise QuizError("Playlist quiz needs at least one playlist_id")
    if req.game_mode == "artist_guess" and req.source_type == "artist":
        raise QuizError("Guess the Artist can't use a single-artist song source")

    requested = ENDLESS_QUESTION_COUNT if req.game_mode in MAX_WRONG_ANSWERS else req.question_count
    pool = await _build_pool(db, req, requested)

    excluded = set(req.excluded_song_ids)
    pool = [s for s in pool if s.id not in excluded]
    pool = list({s.id: s for s in pool}.values())  # dedupe (a song can surface from multiple sources)

    if len(pool) < 4:
        raise QuizError("Not enough songs to build a quiz (need at least 4 with playable previews)")

    # the songs a question can be about — for artist/album guessing, only
    # ones that actually have an artist/album to guess
    candidates = pool
    if req.game_mode in _DISTINCT_OPTION_MODES:
        key = _DISTINCT_OPTION_MODES[req.game_mode][0]
        candidates = [s for s in pool if key(s) is not None]
        if len({key(s) for s in candidates}) < 4:
            thing = "artists" if req.game_mode == "artist_guess" else "albums"
            raise QuizError(f"Not enough different {thing} in these songs — try another song source")

    question_count = min(requested, len(candidates))
    chosen = random.sample(candidates, question_count)

    single_playlist_id = req.playlist_ids[0] if req.source_type == "playlist" and req.playlist_ids else None

    quiz = Quiz(
        creator_id=creator_id,
        playlist_id=single_playlist_id,
        pack_id=pack_id,
        name=req.name,
        source_type=source_type or ("pack" if pack_id else req.source_type),
        difficulty=req.difficulty,
        game_mode=req.game_mode,
        question_count=question_count,
    )
    db.add(quiz)
    await db.flush()

    for position, song in enumerate(chosen):
        difficulty = req.difficulty if req.difficulty != "mixed" else random.choice(_MIXED_DIFFICULTIES)
        offset_ms = CLIP_OFFSET_MS[difficulty]
        if req.game_mode in _DISTINCT_OPTION_MODES:
            distractors = _pick_distinct_distractors(pool, song, req.game_mode, difficulty, count=3)
        else:
            distractors = _pick_distractors(pool, song, difficulty, count=3)
        option_ids = [str(song.id)] + [str(d.id) for d in distractors]
        random.shuffle(option_ids)
        db.add(
            QuizQuestion(
                quiz_id=quiz.id,
                position=position,
                song_id=song.id,
                option_song_ids=option_ids,
                clip_start_offset_ms=offset_ms,
            )
        )

    await db.commit()
    await db.refresh(quiz)
    return quiz


async def get_quiz_public(db: AsyncSession, quiz_id: uuid.UUID) -> QuizPublic | None:
    quiz = await db.get(Quiz, quiz_id)
    if quiz is None:
        return None

    result = await db.execute(
        select(QuizQuestion).where(QuizQuestion.quiz_id == quiz_id).order_by(QuizQuestion.position)
    )
    questions = result.scalars().all()

    # song_id (the correct answer, whose preview_url is the actual clip) is
    # always one of option_song_ids, so one fetch covers both.
    all_song_ids = {uuid.UUID(sid) for q in questions for sid in q.option_song_ids}
    songs_result = await db.execute(select(Song).where(Song.id.in_(all_song_ids)))
    songs_by_id = {s.id: s for s in songs_result.scalars().all()}

    question_publics = [
        QuizQuestionPublic(
            id=q.id,
            position=q.position,
            clip_preview_url=songs_by_id[q.song_id].preview_url,
            clip_start_offset_ms=q.clip_start_offset_ms,
            options=[
                QuizOptionPublic(
                    id=songs_by_id[uuid.UUID(sid)].id,
                    title=songs_by_id[uuid.UUID(sid)].title,
                    artist_name=songs_by_id[uuid.UUID(sid)].artist.name
                    if songs_by_id[uuid.UUID(sid)].artist
                    else None,
                    album=songs_by_id[uuid.UUID(sid)].album,
                    artwork_url=songs_by_id[uuid.UUID(sid)].artwork_url,
                )
                for sid in q.option_song_ids
                if uuid.UUID(sid) in songs_by_id
            ],
        )
        for q in questions
        if q.song_id in songs_by_id
    ]

    return QuizPublic(
        id=quiz.id,
        name=quiz.name,
        source_type=quiz.source_type.value,
        difficulty=quiz.difficulty.value,
        game_mode=quiz.game_mode.value,
        question_count=quiz.question_count,
        questions=question_publics,
    )


async def start_session(db: AsyncSession, user_id: uuid.UUID, quiz_id: uuid.UUID) -> QuizSession:
    quiz = await db.get(Quiz, quiz_id)
    if quiz is None:
        raise QuizError("Quiz not found")

    if quiz.source_type.value == "daily":
        daily = await db.scalar(select(DailyChallenge).where(DailyChallenge.quiz_id == quiz_id))
        if daily.challenge_date != datetime.now(timezone.utc).date():
            raise QuizConflictError("This Daily Challenge has ended — try today's")
        # One attempt: starting counts, so replaying to learn the answers isn't possible.
        already = await db.scalar(
            select(QuizSession.id).where(QuizSession.user_id == user_id, QuizSession.quiz_id == quiz_id).limit(1)
        )
        if already is not None:
            raise QuizConflictError("You've already played today's Daily Challenge")

    session = QuizSession(user_id=user_id, quiz_id=quiz_id)
    db.add(session)
    await db.commit()
    await db.refresh(session)
    return session


def _streak_key(session_id: uuid.UUID) -> str:
    return f"quiz:session:{session_id}:streak"


async def submit_answer(
    db: AsyncSession, user_id: uuid.UUID, session_id: uuid.UUID, req: AnswerSubmitRequest
) -> AnswerResult:
    session = await db.get(QuizSession, session_id)
    if session is None:
        raise QuizError("Session not found")
    if session.user_id != user_id:
        raise QuizForbiddenError("This session belongs to another user")
    if session.completed_at is not None:
        raise QuizError("This session is already complete")

    quiz = await db.get(Quiz, session.quiz_id)
    game_mode = quiz.game_mode.value
    max_wrong = MAX_WRONG_ANSWERS.get(game_mode)
    if max_wrong is not None and session.wrong_answers >= max_wrong:
        raise QuizError("Game over — no more answers accepted in this session")

    question = await db.get(QuizQuestion, req.question_id)
    if question is None or question.quiz_id != session.quiz_id:
        raise QuizError("Question does not belong to this session's quiz")

    already_answered = await db.execute(
        select(UserAnswer).where(
            UserAnswer.session_id == session_id, UserAnswer.question_id == req.question_id
        )
    )
    if already_answered.scalar_one_or_none() is not None:
        raise QuizError("Question already answered")

    difficulty = _effective_difficulty(quiz.difficulty.value, question.clip_start_offset_ms)

    is_correct = req.selected_song_id is not None and req.selected_song_id == question.song_id
    tier = tier_for_response_time(req.response_time_ms, game_mode) if is_correct else None

    streak_before = int(await redis_client.get(_streak_key(session_id)) or 0)
    points = points_for_answer(difficulty, tier, streak_before, game_mode)
    new_streak = streak_before + 1 if is_correct else 0
    await redis_client.set(_streak_key(session_id), new_streak, ex=7200)

    db.add(
        UserAnswer(
            session_id=session_id,
            question_id=req.question_id,
            selected_song_id=req.selected_song_id,
            is_correct=is_correct,
            response_time_ms=req.response_time_ms,
            tier=tier,
            points_awarded=points,
        )
    )
    session.score += points
    if is_correct:
        session.correct_answers += 1
    else:
        session.wrong_answers += 1
    session.best_streak = max(session.best_streak, new_streak)

    await db.commit()

    return AnswerResult(
        is_correct=is_correct,
        correct_song_id=question.song_id,
        tier=tier,
        points_awarded=points,
        current_streak=new_streak,
        session_score=session.score,
        game_over=max_wrong is not None and session.wrong_answers >= max_wrong,
    )


async def complete_session(
    db: AsyncSession, user_id: uuid.UUID, session_id: uuid.UUID, extra_modes: Sequence[str] = ()
) -> QuizSession:
    """[extra_modes] are further leaderboards the score counts toward
    (multiplayer matches add "multiplayer")."""
    session = await db.get(QuizSession, session_id)
    if session is None:
        raise QuizError("Session not found")
    if session.user_id != user_id:
        raise QuizForbiddenError("This session belongs to another user")
    if session.completed_at is not None:
        return session  # idempotent — a retried call mustn't count the score twice

    quiz = await db.get(Quiz, session.quiz_id)
    if quiz.source_type.value == "daily":
        daily = await db.scalar(select(DailyChallenge).where(DailyChallenge.quiz_id == quiz.id))
        played = await stats_service.daily_play_dates(db, user_id)
        streak = stats_service.daily_streak([*played, daily.challenge_date], daily.challenge_date)
        session.score += stats_service.daily_streak_bonus(streak)

    session.completed_at = datetime.now(timezone.utc)
    await db.commit()
    await db.refresh(session)

    await leaderboard_service.record_session(
        session.user_id,
        [quiz.source_type.value, quiz.game_mode.value, *extra_modes],
        session.score,
        session.completed_at,
    )
    return session
