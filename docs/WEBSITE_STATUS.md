# SongGuessor — Website (Next.js) Status

**Last updated:** 2026-09-26
**Code:** `website/` (to be created; not `web/`, which is Flutter's web target)
**Backend:** the existing FastAPI service in `backend/`, the same one the mobile app uses. No separate backend.
**APIs:** [`API_REFERENCE.md`](API_REFERENCE.md) · **Mobile tracker:** [`MOBILE_STATUS.md`](MOBILE_STATUS.md)

Legend: ✅ done · 🟡 in progress · ⬜ not started

## Decisions (2026-09-26)

- **Same repo:** the website lives in `website/`, next to `lib/` and `backend/`. Split it out only if a separate team or separate access is needed.
- **Catch up first, then build in parallel:** the website first reaches everything the mobile app already does (see MOBILE_STATUS.md). After that, each new feature is built for mobile and web together.
- **Update the docs after every task:** mark the status, tick "Next up", add a change-log row, and update API_REFERENCE.md if an endpoint changed.

## Stack

| Layer | Choice |
|---|---|
| Frontend | Next.js (App Router) + TypeScript |
| Styling | Tailwind CSS, matching the mobile app's colors |
| API | the shared FastAPI `/api/v1` (see API_REFERENCE.md) |
| Audio | HTML5 `<audio>` with iTunes 30-second preview URLs (the same ones the app uses) |
| Auth | the same JWT pair as mobile, via `/auth/login` + `/auth/refresh` |

## Phases

Catch-up order: **W0 → W2 → W3 → W4 → W5**, which gets the website level with the app. W1 and W6 come after.

| Phase | Scope | APIs used | Backend changes | Status |
|---|---|---|---|---|
| W0 | Setup: `website/` Next.js app, lint, env config (`NEXT_PUBLIC_API_URL`), API client, health check | `/health` | B1 (CORS origins) | ⬜ |
| W2 | Accounts: login, register, forgot/reset password, session refresh, logout | `/auth/*`, `/users/me` | — | ⬜ |
| W3 | Core game: quiz config, play screen (audio + timer + answers), checkpoint scoring, results | `/quizzes*`, `/quiz-sessions/*` | — | ⬜ |
| W4 | All sources: artist / genre / playlist quizzes, quiz packs, the 6 game modes | `/artists/*`, `/genres/*`, `/playlists/import`, `/quiz-packs*` | — | ⬜ |
| W5 | Player features: profile + stats + history, leaderboards (period/mode), daily challenge | `/users/me/*`, `/leaderboards`, `/daily-challenge*` | — | ⬜ |
| W1 | Public pages (after catch-up; the app has none): landing, "get the app" links, public leaderboard, daily challenge teaser | public endpoints | B2 (public read endpoints), B3 (rate-limit key) | ⬜ |
| W6 | Quality + launch: responsive/mobile web, accessibility, tests (Playwright), CI, deploy | — | — | ⬜ |

Backend change IDs (B1–B3) are defined in
[`API_REFERENCE.md` → "What the website needs"](API_REFERENCE.md#what-the-website-needs-from-the-backend-gaps).

## Keeping web and mobile in step

- Game rules (scoring tiers, streak bonuses, difficulty) come from
  `GAMEPLAY_MECHANICS.md`. The web must match mobile, not reinvent them.
- The server is the source of truth for scores (`/quiz-sessions/{id}/answers`).
  The client-side score is display only.
- When mobile ships a feature that needs a new endpoint, add it to
  `API_REFERENCE.md` with the web phase that will use it.

## Next up

1. [x] Agree scope: catch up to the mobile app, then build both in parallel
2. [ ] Website design spec (look and feel, auth handling, structure)
3. [ ] W0 setup

## Change log

| Date | Change |
|---|---|
| 2026-09-26 | Tracker created (phases W0–W6). |
| 2026-09-26 | Decided: same repo (`website/`), catch up to the app first, update docs after every task. W1 public pages moved after catch-up. |
