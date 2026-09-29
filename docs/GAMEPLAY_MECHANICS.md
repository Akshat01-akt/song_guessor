# Gameplay Mechanics — Checkpoint Scoring & Custom Quiz

Detailed spec for the core "guess the song" loop. Supersedes the flat
speed-bonus table in `DEVELOPMENT_PLAN.md` §4 — see that section for the
pointer back here.

## 1. The checkpoint clip

Every question plays a single 15-second clip. Six checkpoints break it into
scoring tiers — the earlier a correct guess lands, the more it's worth:

| Tier | Window | Multiplier |
|---|---|---|
| 1 | 0.00s – 3.00s | 100% |
| 2 | 3.01s – 5.00s | 85% |
| 3 | 5.01s – 7.00s | 70% |
| 4 | 7.01s – 9.00s | 55% |
| 5 | 9.01s – 12.00s | 40% |
| 6 | 12.01s – 15.00s | 25% |
| — | no guess by 15.00s | 0% (missed) |

**Rules:**
- All four answer options are visible from the start of playback — this is a
  buzz-in mechanic, not a reveal-after-listening one. The player can lock in
  a guess the instant they recognize the song.
- **One guess per question.** Submitting any answer — right or wrong — locks
  the question immediately, stops playback, and reveals the correct answer
  (`SongOptionTile`'s `correct`/`wrong` states already support this). No
  second attempt.
- The checkpoint tiers are a fixed constant shared by every quiz mode and
  every difficulty — they do not change with difficulty. What difficulty
  changes is described in §2.
- UI: a horizontal timeline under the `PlayerBar` progress bar with tick
  marks at 3/5/7/9/12/15s, each zone labeled with its multiplier, plus a
  live "points if you guess now" readout that ticks down through the tiers
  as the clip plays — makes the tradeoff (wait for certainty vs. guess for
  points) visible in real time rather than a hidden formula.

## 2. Difficulty levels

Difficulty is a quiz-level setting (chosen once per quiz, or per-question in
"Mixed" mode), separate from the checkpoint tiers above. It changes three
things:

| | Easy | Medium | Hard |
|---|---|---|---|
| Base points | 100 | 150 | 250 |
| Clip start offset | 0s (start of preview) | ~5s in | ~10–15s in |
| Answer distractors | different artist & genre | same genre, different artist | same artist, or same genre+era (near-miss) |

**Final score for a question:**
```
points = round(base(difficulty) × tier_multiplier) × streak_multiplier(current_streak)
```
(`streak_multiplier` is the existing table in `DEVELOPMENT_PLAN.md` §4: 2×
streak +10%, 3× +20%, 5× +50%, 10× +100%.)

**Assumption flagged — clip-start offset is an approximation.** True
"start at the hook" clipping needs song-level timestamp metadata (where the
chorus actually falls), which none of the free preview sources
(`docs/DEVELOPMENT_PLAN.md`'s Deezer/iTunes audio strategy) reliably
provide. For MVP, difficulty instead offsets into the ~30s preview clip
itself — Deezer/iTunes previews are commercially chosen to already center
on a recognizable part of the track, so a 0s offset is a reasonable proxy
for "the hook" and a 10–15s offset reliably lands somewhere less familiar.
This is good enough to feel like a real difficulty curve without needing
audio-analysis data we don't have. Worth revisiting if a future audio
source provides real section timestamps.

**"Mixed" difficulty**: quiz rotates Easy/Medium/Hard per question rather
than fixing one for the whole quiz — flagged here as a mode to support in
the config shape (§4) even if the UI for it comes later.

## 3. Custom Quiz Builder

The most flexible mode — the player assembles their own song pool instead
of picking a single artist/genre/playlist.

```
Step 1 — Add sources (repeatable, combinable)
   ├── Paste a playlist link → import → adds its tracks to the pool
   ├── Search an artist → adds their catalog to the pool
   └── Pick a genre → adds that genre's pool to the pool
        ↓
Step 2 — Review pool
   Checklist of every track pulled in from every source so far;
   dedupe by (title, artist); uncheck to exclude, "Select all" to include
        ↓
Step 3 — Rounds
   Question count (5–30, stepper)
        ↓
Step 4 — Difficulty
   Easy / Medium / Hard / Mixed
        ↓
Step 5 — Review & start
   Optional name → "Start Now" or "Save Quiz" (save persists it for replay/
   sharing — ties into the social/sharing features in Phase 16)
```

Sources are additive within one custom quiz — e.g. a playlist plus one
extra artist search is a single pool, not two separate quizzes. This reuses
the same `MusicProvider`/audio-resolver pipeline already planned; the
builder just doesn't stop after one source the way Artist/Genre/Playlist
quiz modes do.

## 4. Updated config shape

```dart
enum QuizDifficulty { easy, medium, hard, mixed }
enum QuizSourceType { random, artist, genre, playlist, custom }

class QuizConfig {
  QuizSourceType sourceType;
  QuizDifficulty difficulty;
  int questionCount;

  // populated depending on sourceType / custom builder selections
  List<String> playlistIds;
  List<String> artistIds;
  List<String> genres;
  List<String> excludedSongIds; // pool minus user-deselected tracks
}
```

Checkpoint tiers are **not** part of this config — they're a shared
constant (`kClipCheckpoints = [3, 5, 7, 9, 12, 15]` seconds), same object
the quiz engine and the player UI both read from.

## 5. Backend ERD deltas (vs. `DEVELOPMENT_PLAN.md` §5)

- `quizzes`: add `difficulty`, `question_count`, `source_type` (matches
  `QuizSourceType` above).
- `quiz_questions`: add `clip_start_offset_ms` (resolved at generation time
  from the difficulty rule in §2), `correct_song_id`, `option_song_ids`
  (json array — the 4 choices, correct answer included).
- `user_answers`: add `response_time_ms` (elapsed time within the 15s clip
  when the guess was submitted), `tier` (1–6, or null if missed),
  `points_awarded`.

No new tables needed — this fits inside the ERD already sketched in the
main plan.

## 6. Game modes

A quiz has a **game mode** (how it's played) independent of its **song
source** (random / artist / genre / playlist / custom / pack) — any mode can
run on any source, except Guess the Artist on a single-artist source.
Stored as `quizzes.game_mode`; the backend owns every rule below
(`app/services/quiz_service.py`), the client mirrors the scoring only for
its live readout (`lib/features/quiz/domain/checkpoint_scoring.dart`).

| Mode | Play | Scoring (`base(difficulty) × multiplier × streak_multiplier`) |
|---|---|---|
| Classic | §1: unlock 3/5/7/9/12s clip levels, 60s guess clock | §1 tier table |
| Speed Guess | clip plays straight through; 10s guess clock | by real guess time: ≤2s 150%, ≤4s 125%, ≤6s 100%, ≤8s 75%, ≤10s 50% |
| Progressive Reveal | 0.5/1/2/4/8s stages; the next one plays automatically 2s after each finishes; 5s after the last, it's a miss | by stage: 300% / 250% / 200% / 150% / 100% |
| Guess the Artist | 4 options, each a different artist | §1 tier table |
| Guess the Album | 4 options, each a different album | §1 tier table |
| Streak | up to 30 questions; the first wrong answer or miss ends it | §1 tier table + bonus at 3/5/10/20 in a row: +50/+100/+250/+500 |
| Lives | up to 30 questions; 3 wrong answers or misses end it | §1 tier table |

For streak/lives the server rejects answers once the player is out and
returns `game_over: true` on the answer that ended it.

Leaderboards and the profile's per-mode breakdown are keyed by game mode;
leaderboards also keep per-source boards (`mode=artist`, `mode=pack`, ...).

Planned modes that need more than the 30s preview + metadata we have:
Complete the Lyrics (licensed lyrics API), Emoji Song (authored clues),
Instrumental / Audio Round (stem separation), Reverse Song (server-side
audio processing), and Tournament. 1v1 Battle and Multiplayer Room
are live rooms — see §8.

## 7. Daily Challenge

One shared quiz per **UTC** day (resets 05:30 IST), identical for every
player: 10 random songs, Mixed difficulty, Classic rules, source type
`daily`. It's created lazily by the first `GET /daily-challenge` of the day
(`daily_challenges` row, unique per date — concurrent first requests
converge on one).

- **One attempt.** Starting a session counts: a second
  `POST /quizzes/{id}/sessions` returns 409, and leaving mid-quiz still
  uses the attempt, so replaying to learn the answers isn't possible.
  Only today's challenge can be started.
- **Streak bonus.** Completing it on consecutive days builds a daily
  streak; each completion adds `25 × min(streak, 10)` points (+25 … +250)
  to that session's score, so it also counts on the global leaderboards.
- **Daily leaderboard.** `GET /daily-challenge/leaderboard`: today's
  completed attempts, highest score first, ties to whoever finished first.

## 8. Multiplayer (1v1 Battle, Multiplayer Room)

Everyone in a room plays the **same quiz at the same time**, with Classic
scoring (§1 checkpoint tiers + streak multiplier), each answer scored by the
same server code as solo play.

- **Private room:** 2–8 players join with a 6-character code; the host picks
  source, difficulty and question count (5–20) and presses Start.
  "Challenge a friend" is a private room capped at 2.
- **Quick match (1v1):** two waiting players are paired and the game starts
  by itself — random songs, 10 questions, Mixed difficulty.
- **A round:** 3 s countdown while the clip loads → 15 s to answer (+1.5 s
  for network lag) → 4 s reveal of the correct song, everyone's points and
  the standings. The round ends early once every connected player answered.
  No answer = a miss (0 points, streak resets).
- **Response time:** measured by the player's device from when its clip
  started, but never counted as more than 1.5 s faster than the server saw
  the answer arrive.
- **Result:** highest score wins; equal top scores are a **draw**; everyone
  else loses. A player who leaves mid-game (or is gone for more than 30 s)
  keeps their points but gets a **loss**. If only one player is left, the
  game ends and they win.
- **Counting:** match points count toward the player's stats, the global
  boards and the **Multiplayer** leaderboard; the profile also shows games,
  wins, losses, draws and win rate.
