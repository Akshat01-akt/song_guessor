# SongGuessor — Development Plan

A music-trivia game built in Flutter. Users register, pick a quiz mode (random,
artist, genre, or an imported playlist), listen to a clip, and guess the song
for points/streaks/leaderboard rank.

> **Assumptions locked in for this plan** (call these out if you want them
> changed — they drive the package/backend choices below):
> - **Backend:** FastAPI + PostgreSQL + Redis, in a separate service — not
>   Supabase. It lives in `backend/` in this repo, next to the Flutter client.
> - **Music provider (MVP):** iTunes Search API for metadata/artwork/preview
>   audio (artist/genre/random quiz modes) + Deezer for playlist import only.
>   Switched from the originally-planned Spotify Web API after live testing
>   showed Deezer's track search/chart/artist-top endpoints return empty
>   results from some regions (verified from an India-geolocated IP) — see
>   `app/services/audio_sources/` for the split. No API keys/auth needed for
>   either provider at this scale.
> - **State management:** `flutter_riverpod` (no code-generation variant) —
>   simplest option that satisfies the async/provider needs below.

---

## 0. Status trackers

Live phase status is tracked in separate files, not here:

- [`MOBILE_STATUS.md`](MOBILE_STATUS.md) — Flutter app phases, what's done, what's next
- [`WEBSITE_STATUS.md`](WEBSITE_STATUS.md) — Next.js website phases (W0–W6)
- [`API_REFERENCE.md`](API_REFERENCE.md) — the shared FastAPI endpoints both clients use

---

## 1. Architecture

Feature-based Clean Architecture:

```
lib/
├── app/            # app.dart, router, theme, env config
├── core/           # constants, errors, network, storage, utils, shared widgets
├── features/
│   ├── auth/
│   ├── home/
│   ├── quiz/           # quiz config + quiz engine + game screen
│   ├── playlist/
│   ├── artist/
│   ├── genre/
│   ├── leaderboard/
│   ├── profile/
│   └── settings/
└── main.dart
```

Each feature: `data/` (remote + local datasources, repository impl) →
`domain/` (entities, repository interface, use cases) → `presentation/`
(screens, widgets, Riverpod notifiers).

Data flow: `Screen → Riverpod Notifier → UseCase → Repository → RemoteDataSource (Dio) → FastAPI`.

### Quiz engine

One engine reused by every quiz mode (random/artist/genre/playlist/daily):

```
QuizEngine
├── loadQuestions()   ├── submitAnswer()   ├── pauseQuiz()
├── startQuiz()        ├── calculateScore() ├── resumeQuiz()
├── playQuestion()     ├── updateStreak()   ├── nextQuestion()
└── finishQuiz()
```

### Music provider abstraction

Don't couple the app to Spotify directly — go through an interface so
Apple Music / YouTube Music can be added later without touching the quiz
engine:

```dart
abstract class MusicProvider {
  Future<List<Song>> getPlaylistSongs(String playlistId);
  Future<List<Artist>> searchArtists(String query);
  Future<List<Song>> getArtistSongs(String artistId);
  Future<List<Song>> getSongsByGenre(String genre);
}
```

---

## 2. Tech stack

| Layer | Choice |
|---|---|
| Client | Flutter + Dart |
| State management | `flutter_riverpod` |
| Routing | `go_router` |
| Networking | `dio` |
| Models/codegen | `freezed` + `json_serializable` |
| Audio | `just_audio` |
| Backend | Python, FastAPI, SQLAlchemy, Alembic |
| Database | PostgreSQL |
| Cache / leaderboards / sessions | Redis |
| Auth | JWT issued by FastAPI |
| Music metadata/audio | iTunes Search API (artist/genre/random) + Deezer (playlist import only) |
| Crash/analytics | Firebase Crashlytics + Analytics |
| Design | Figma |

### MCP setup for this project (Claude Code)

| MCP | Priority | Purpose |
|---|---|---|
| Context7 | ★★★★★ | current docs for Flutter/Riverpod/Dio/go_router/Freezed/just_audio/FastAPI |
| Figma | ★★★★★ | pull design context straight from Figma into implementation |
| GitHub | ★★★★ | issues/PRs/repo management |
| Filesystem | ★★★★ | scoped access to this project directory |
| Playwright | ★★★ | later — Flutter Web UI flow testing |

Set these up incrementally; Context7 + Filesystem first, Figma once the
design system exists.

---

## 3. Phase-wise development

| Phase | Scope | Duration |
|---|---|---|
| 0 | Product planning — PRD, DB ERD, API spec, Figma design system | 2–3 days |
| 1 | Project setup — Flutter project, flavors, lint/format, CI, core deps | 1–2 days |
| 2 | Design system — Figma + `AppTheme`/`AppColors`/`AppTypography`, reusable widgets | 3–5 days |
| 3 | Authentication — splash, login, register, forgot password, session check | 3–4 days |
| 4 | User profile — avatar, favorite genres/artists, stats | 2–3 days |
| 5 | Music provider integration — `MusicProvider`, `SpotifyProvider`, search, playlist import, caching | 5–7 days |
| 6 | Home screen — daily challenge, quick play, quiz shortcuts, recents | 3–4 days |
| 7 | Quiz configuration — type → difficulty → question count → clip length | 4–5 days |
| 8 | Quiz engine — question generation, playback, scoring, streaks, pause/resume | 7–10 days |
| 9 | Random quiz mode | 2–3 days |
| 10 | Artist quiz mode | 2–3 days |
| 11 | Genre quiz mode | 2–3 days |
| 12 | Playlist quiz mode — paste URL → validate → import → preview → generate | 5–7 days |
| 13 | Result screen — score, accuracy, streak, share | 3–4 days |
| 14 | Leaderboards — global/weekly/monthly, Redis-backed | 4–5 days |
| 15 | Daily challenge — shared quiz + global leaderboard | 3–4 days |
| 16 | Social — friends, challenge links, private rooms (prep for multiplayer) | 5–7 days |
| 17 | Multiplayer (post-MVP) — WebSocket rooms via FastAPI + Redis | — |
| 18 | Analytics — DAU/MAU, funnel + failure events | — |
| 19 | Monetization (post-MVP) — free vs premium tiers | — |
| 20 | Testing — unit (scoring/streak/randomization), widget, integration | 5–7 days |
| 21 | CI/CD — GitHub Actions: analyze → test → build → release | 3–5 days |
| 22 | Web client — Next.js frontend on the same FastAPI backend (built in parallel with mobile) | TBD |

**MVP = phases 0–14.** Solo, part-time: roughly 8–12 weeks, driven mostly by
how much friction the Spotify integration turns out to have.

### Recommended build order

1. Repo/project/MCP setup → 2. Figma design system + app theme/nav →
3. Auth → 4. Backend + DB + music-provider abstraction → 5. Home + random
quiz + quiz config → 6. Quiz engine → 7. Artist + genre quiz →
8. Playlist quiz → 9. Results/history/profile → 10. Leaderboard + daily
challenge + animation polish → 11. Testing, perf, release.

---

## 4. Scoring model

Superseded by the checkpoint-based mechanic in
[`GAMEPLAY_MECHANICS.md`](GAMEPLAY_MECHANICS.md) — full spec (checkpoint
tiers, difficulty semantics, custom quiz builder) lives there. Summary:

```
points = round(base(difficulty) × tier_multiplier(guess_time)) × streak_multiplier

base:      easy 100 · medium 150 · hard 250
tier:      0-3s 100% · 3-5s 85% · 5-7s 70% · 7-9s 55% · 9-12s 40% · 12-15s 25% · missed 0%
streak:    2x +10% · 3x +20% · 5x +50% · 10x +100%
```

---

## 5. Database sketch (PostgreSQL)

`users`, `artists`, `songs`, `playlists`, `playlist_songs`, `quizzes`,
`quiz_questions`, `quiz_sessions`, `user_answers`. Redis holds
`leaderboard:global`, `leaderboard:weekly`, `quiz:session:<id>`, and cached
provider lookups (`artist:spotify:<id>`, `playlist:spotify:<id>`) to stay
inside Spotify's rate limits.

---

## 6. Making it feel like a *game*, not a metadata browser

Ideas beyond the base MVP, roughly in the order they'd pay off:

- **Feedback juice**: haptic tick on tap, a distinct sound (not just visual)
  for correct/wrong, animated point counter that ticks up rather than
  snapping, screen-shake or color-flash on streak milestones.
- **Streak recovery / forgiveness**: one "streak freeze" per day so a single
  slip doesn't reset progress to zero — keeps retention without diluting
  challenge.
- **Difficulty that's actually about the clip, not just the song**: shrink
  the audio window (15s → 8s → 3s) and/or start the clip from a
  less-recognizable part of the track (not always the hook) as difficulty
  rises.
- **Distractor quality**: wrong-answer options should be same-artist/
  same-genre/same-era near-misses, not random songs — that's what makes a
  "medium" question actually feel medium.
- **Achievements/badges**: "Genre Master: Pop", "10-day streak", "Perfect
  round" — cheap to build on top of `user_answers`, strong retention lever.
- **Post-quiz breakdown, not just a score**: which songs they missed, their
  fastest/slowest answer, a "you're strongest in X genre" line — makes the
  result screen worth reading instead of just glancing at the number.
- **Anti-cheat basics**: reject answers submitted faster than audio playback
  could plausibly allow; rate-limit answer submission per session.
- **Offline/poor-network resilience**: pre-fetch the next question's audio
  while the current one plays; show a clear "audio unavailable, skipping"
  state instead of a stuck spinner — Spotify preview URLs are not always
  present for every track.
- **Accessibility**: captions/lyrics-snippet fallback for hearing-impaired
  players (also doubles as the "Finish the Lyrics" mode from Phase 21+),
  scalable text, color-blind-safe correct/incorrect states (don't rely on
  red/green alone).
- **Session pacing**: a "quick 60-second round" mode for casual pickup play,
  separate from the full 10–20 question quiz — different engagement pattern
  than deliberate quiz-taking.

---

## 7. Guardrails before scaling past personal use

- iTunes Search API and Deezer's public API are both unauthenticated and
  undocumented in terms of rate limits/ToS guarantees for this kind of use —
  fine for building the game, worth revisiting (rate limiting, caching,
  attribution, or a paid/partner tier) before any public/commercial launch.
- Don't design the MVP around "every playlist plays in full" — build against
  whatever audio the provider actually licenses you to play (30-second
  previews, here), and treat that as the product constraint, not a temporary
  workaround.
- Deezer's track-level endpoints (search/chart/artist-top) were observed
  returning empty results from an India-geolocated IP — if the backend is
  hosted somewhere with a similar regional gap, re-verify live before relying
  on any *new* Deezer track functionality beyond the playlist-import path
  already built around this.
