# SongGuessor — Website (Next.js) Status

**Last updated:** 2026-09-26
**Code:** `website/` (not `web/`, which is Flutter's web target)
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
| W0 | Setup: `website/` Next.js app, lint, env config (`NEXT_PUBLIC_API_URL`), API client, health check | `/health` | B1 (CORS origins) | ✅ |
| W2 | Accounts: login, register, forgot/reset password, session refresh, logout | `/auth/*`, `/users/me` | — | ✅ |
| W3 | Core game: quiz config, play screen (audio + timer + answers), checkpoint scoring, results | `/quizzes*`, `/quiz-sessions/*` | — | ✅ |
| W4 | All sources: artist / genre / playlist quizzes, quiz packs, the 6 game modes | `/artists/*`, `/genres/*`, `/playlists/import`, `/quiz-packs*` | — | ✅ |
| W5 | Player features: profile + stats + history, leaderboards (period/mode), daily challenge | `/users/me/*`, `/leaderboards`, `/daily-challenge*` | — | ✅ |
| W1 | Public pages (after catch-up; the app has none): landing, "get the app" links, public leaderboard, daily challenge teaser | public endpoints | B2 (public read endpoints), B3 (rate-limit key) | ⬜ |
| W6 | Quality + launch: responsive/mobile web, accessibility, tests (Playwright), CI, deploy | — | — | ⬜ |
| W7 | Multiplayer: 1v1 Battle (quick match, challenge a friend) and Multiplayer Room — lobby, live rounds, results | `/rooms*`, `/ws/rooms/{code}`, `/ws/quick-match` | done (2026-09-29) | 🟡 |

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
2. [x] Website design spec (look and feel, auth handling, structure)
3. [x] W0 setup
4. [x] W5: profile page (rank card, stats, points by mode, history, theme, log out) and leaderboard page (period/mode filters, podium, your standing)
5. [x] W5: daily challenge page (`/daily`)
6. [ ] W7 multiplayer screens (backend ready) — plan 2 of the multiplayer spec
7. [ ] W1 public pages or W6 quality/launch — to be decided

## Change log

| Date | Change |
|---|---|
| 2026-09-26 | Tracker created (phases W0–W6). |
| 2026-09-26 | Decided: same repo (`website/`), catch up to the app first, update docs after every task. W1 public pages moved after catch-up. |
| 2026-09-26 | W0–W4 built (commit f9f4cc4): setup, accounts, core game, all sources, 7 game modes, quiz packs. |
| 2026-09-26 | W5: `/profile` (header, tier/rank card with progress, 6 stat tiles, points by mode with share bars, recent quizzes, appearance switch, log out) and `/leaderboard` (period + mode filters, animated podium, ranked rows, "your rank" bar that sticks above the tab bar on phones and sits in a side column on desktop; polls every 60s). Checked at 375/820/1440 px, light and dark, no horizontal scroll. |
| 2026-09-26 | Animated music backdrops on every screen (`components/music-backdrop.tsx`): a different mix of notes, sound wave, record, bars per screen; CSS-only, frozen under reduced motion. |
| 2026-09-26 | W5 done: `/daily` (date + live countdown to the reset, facts, streak message with a 10-step bonus meter, play / in-progress / result states, today's leaderboard). A daily quiz's Leave and results buttons return to `/daily`. |
| 2026-09-26 | Fix: icon buttons (question-count −/+, Leave quiz ×, artist Clear ×) rendered 0 px wide in both themes — `Button` now has `size` (`md`/`sm`/`icon`/`icon-sm`) instead of callers overriding padding. |
| 2026-09-26 | UX: per-page tab titles, music-themed 404 page, keyboard-shortcut hint during play (devices with a mouse), dot on Home while today's challenge is unplayed, Home stays highlighted on `/daily`, shared `LeaderboardRow`. |
| 2026-09-26 | Fix: side-by-side full-width buttons (dialogs, results) overflowed their container after the icon-button fix; only icon sizes keep `shrink-0` now. |
| 2026-09-26 | Animations: `HoverCard` (quiz/mode/pack cards) gets a pointer-following glow in the card's colour, an equalizer rising along the bottom, an icon bop and arrow nudge on hover, and a ripple on press/tap. Home: name drops in letter by letter; new `QuickPlayHero` with 3D tilt toward the pointer, drifting blobs, light sweep, spinning record with a tonearm that drops on hover, sonar-pulsing play button with rising notes, and an equalizer strip. Reduced motion freezes all of it. |
| 2026-09-26 | Dark is the default theme. `Watermark` corner icons animated to match their meaning on all quiz/mode/pack cards and Profile containers; light sweep on the rank card and Your-rank card; podium stage lights and crown sparkles; aurora glows + twinkling specks behind every screen. |
| 2026-09-26 | Renamed to **Songzy**: brand mark uses the logo, tab titles, favicon/apple icon from `logo_one`. New once-per-session splash (`components/splash-screen.tsx`). Fix: the pre-paint theme script was imported from a client module and rendered as `function(){…}`, so it never ran — both head scripts now live in `lib/init-scripts.ts`. |
| 2026-09-26 | Home greeting is now `TimeOfDayCard`: animated sky per time of day (same periods/scenes as the app) with the period and current time. Profile name card restyled like Quick Play: shared `VinylStage`, `SonarNotes` and `useTilt` extracted into `quick-play-hero.tsx`. |
| 2026-09-29 | W7 added. Multiplayer backend done (rooms, quick match, WebSockets — see API_REFERENCE.md "Multiplayer"); website screens not started. |
| 2026-09-30 | Database moved to Supabase Postgres (Mumbai) — `backend/scripts/migrate_to_supabase.sh` copies the local DB and checks row counts; backend connects through Supabase's transaction pooler (`NullPool`, no prepared-statement cache). No app/website changes; they still only talk to the backend. |
