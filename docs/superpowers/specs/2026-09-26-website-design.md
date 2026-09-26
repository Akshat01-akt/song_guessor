# Website (Next.js) — Design Spec

**Date:** 2026-09-26 · **Tracker:** [`docs/WEBSITE_STATUS.md`](../../WEBSITE_STATUS.md)

## Goal

A browser version of SongGuessor that does everything the mobile app does
today (catch-up phases W0 → W2 → W3 → W4 → W5), running against the same
FastAPI backend (`backend/`, see [`docs/API_REFERENCE.md`](../../API_REFERENCE.md)).
After catch-up, new features ship on mobile and web together.

**Success:** a player can register or log in on the web, then play every
source (quick play, artist, genre, playlist, quiz packs, daily challenge) in
every live game mode (classic, speed, progressive, artist guess, album
guess, streak, lives). They can see results, profile stats and history,
and leaderboards, and all of it shares one account and one set of scores
with the app.

## Decisions

| Topic | Decision | Why |
|---|---|---|
| Location | `website/` in this repo | the backend and docs live here; see WEBSITE_STATUS.md |
| Framework | Next.js (App Router) + TypeScript + Tailwind CSS | requested |
| Rendering | client-rendered pages behind a login guard. The browser calls the API directly. | every screen is per-user; direct calls keep rate limits per player (avoids backend change B3) |
| Server state | TanStack Query | caching + invalidation after a quiz, the same role Riverpod providers play in the app |
| Auth | same JWT pair as mobile, stored in `localStorage`. On a 401, refresh once and retry; concurrent 401s share one refresh. | mirrors `lib/core/network/dio_client.dart`. Tradeoff: tokens can be read by page scripts. Moving to httpOnly cookies later needs backend changes. |
| Animation | `motion` (Framer Motion) | page transitions, staggered lists, animated counters, answer reveal |
| Look | **its own muted palette**, not the app's neon green. Warm neutrals, a sage primary and a clay accent, soft borders, a serif display face. Light + dark themes. | user asked for a sober, aesthetic web theme |

## Theme

| Token | Light | Dark |
|---|---|---|
| background | `#F5F3EE` warm paper | `#131416` |
| surface | `#FFFFFF` | `#1B1C1F` |
| border | `#E4E0D8` | `#2A2B2F` |
| text / muted | `#1E1F22` / `#6B6A66` | `#ECEAE4` / `#9A9893` |
| primary (sage) | `#5E7D6A` | `#8FB09A` |
| accent (clay) | `#B07A5B` | `#D3A284` |
| success / error | `#5E8A6A` / `#B0625B` | `#8FBF9C` / `#D48C84` |

Game-mode accents are muted too: classic sage, speed ochre, progressive
slate, artist mauve, album teal, streak terracotta, lives rose. Rank tiers
(bronze → legend) get desaturated metals.

Fonts: **Fraunces** (headings, scores) + **Inter** (UI), via `next/font`.

Motion rules: 150–400 ms ease-out, no bouncing on text, honours
`prefers-reduced-motion`. Signature moments: equalizer bars while a clip
plays, scores that count up, option tiles that settle into correct/wrong
colours, and the results card staggering in.

## Pages

| Route | Mirrors (app) | Phase |
|---|---|---|
| `/login`, `/register`, `/forgot-password` | auth screens | W2 |
| `/` (home) | Home tab: greeting, quick play, source shortcuts, daily card | W3/W5 |
| `/play` | Play tab: game modes, quiz packs, "coming soon" modes | W4 |
| `/quiz/new?mode=&source=` | quiz config: source, artist search / genre pick / playlist import, difficulty, question count (5–30) | W3/W4 |
| `/quiz/[id]` | "Ready?" dialog → play → results | W3 |
| `/daily` | daily challenge: status, streak bonus, countdown, daily leaderboard | W5 |
| `/leaderboard` | period (all time / monthly / weekly) × mode filter, podium, your rank | W5 |
| `/profile` | tier card, stats grid, points by mode, recent quizzes, theme toggle, log out | W5 |

Desktop shows a left sidebar; small screens show a bottom tab bar, like the app.

## Game engine (must match the app)

Ported from `lib/features/quiz/presentation/quiz_play_notifier.dart` and
`lib/features/quiz/domain/checkpoint_scoring.dart`, as one `useQuizPlay` hook
built on an HTML `<audio>` element:

- The session starts only after the player confirms "Ready?". The dialog
  warns that daily challenge attempts are single-use.
- Clip levels: classic and the other modes 3/5/7/9/12 s, unlock-only
  (levels never go back), unlimited replays. Speed: one 10 s level. Progressive:
  0.5/1/2/4/8 s stages, auto-advancing 2 s after each ends, a miss 5 s after the last.
- Guess clock: 60 s (speed 10 s). When it runs out → automatic miss.
- Submit `response_time_ms` = the real guess time (speed) or the current level's length (others).
- Lives mode shows 3 hearts. Streak/lives end on `game_over`.
- Reveal pause: 1.4 s (2.5 s after a timeout), then advance or `complete`.
- Live "points if correct" preview uses the same tier, streak and bonus tables. The server's score is always the one shown after submit.

## Out of scope (for catch-up)

Public/landing pages (W1), avatar and favourites, custom quiz builder, a
richer results screen, and the deferred hard modes. Each gets built for
mobile and web together later.

## Testing

- `npm run lint` + `npm run build` (type-check) must pass.
- Unit tests (Vitest) for the scoring port. Its expectations are copied from the
  app's `test/checkpoint_scoring_test.dart` so the two can't drift.
- Manual end-to-end run against the local backend: register → quick play →
  finish → profile/leaderboard updated.
