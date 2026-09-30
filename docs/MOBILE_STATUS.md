# SongGuessor — Mobile App (Flutter) Status

**Last updated:** 2026-09-26
**Code:** `lib/` (Flutter), talks to the shared backend in `backend/`.
**APIs:** [`API_REFERENCE.md`](API_REFERENCE.md) · **Website tracker:** [`WEBSITE_STATUS.md`](WEBSITE_STATUS.md)
**Full plan / rationale:** [`DEVELOPMENT_PLAN.md`](DEVELOPMENT_PLAN.md) · **Game rules:** [`GAMEPLAY_MECHANICS.md`](GAMEPLAY_MECHANICS.md)

Legend: ✅ done · 🟡 partial · ⬜ not started · ⏸ deferred on purpose

## Summary

The MVP gameplay loop works end to end on Android and iOS: sign up, pick a
quiz, play, score, climb leaderboards, and play the daily challenge. What's
left for MVP is polish around the results screen and profile, plus tests
and CI.

## Phases

| Phase | Scope | Status | Notes |
|---|---|---|---|
| 0 | Product planning (PRD, ERD, API) | ✅ | `PRD.md`, `DEVELOPMENT_PLAN.md`, `GAMEPLAY_MECHANICS.md` |
| 1 | Project setup | 🟡 | Flutter + Riverpod + go_router + Dio set up. No build flavors, no CI (see 21). |
| 2 | Design system | ✅ | `lib/app/theme`, shared widgets in `lib/core/widgets`, light/dark mode, animated music backgrounds (`MusicBackground`) |
| 3 | Authentication | ✅ | splash, login, register, forgot/reset password, token refresh |
| 4 | User profile | 🟡 | stats, rank/tier card and points by mode are done. Avatar and favourite genres/artists are missing. |
| 5 | Music providers | ✅ | iTunes (search/artist/genre/random) + Deezer (playlist import) |
| 6 | Home screen | ✅ | quick play, daily challenge card, shortcuts |
| 7 | Quiz configuration | ✅ | type → difficulty → count → clip |
| 8 | Quiz engine | ✅ | checkpoint scoring, streaks, "Ready?" pre-start dialog |
| 9–12 | Random / artist / genre / playlist modes | ✅ | plus curated quiz packs |
| — | Game modes | ✅ | speed, progressive, artist_guess, album_guess, streak, lives |
| — | Custom quiz builder | ⬜ | `custom` source exists in the model but has no UI (GAMEPLAY_MECHANICS §3) |
| 13 | Results screen | 🟡 | basic score view only. No per-song breakdown, no share. |
| 14 | Leaderboards | ✅ | all-time/weekly/monthly, per mode, tiers |
| 15 | Daily challenge | ✅ | one attempt/day + daily leaderboard |
| 16 | Social | ⬜ | friends, challenge links, private rooms |
| 17 | Multiplayer (1v1 Battle + Multiplayer Room) | 🟡 | Backend done (rooms, quick match, WebSockets, stats). App screens next — plan 3 of `superpowers/specs/2026-09-29-multiplayer-design.md`. |
| 18 | Analytics / Crashlytics | ⬜ | no Firebase dependency yet |
| 19 | Monetization | ⏸ | post-MVP |
| 20 | Testing | 🟡 | `test/checkpoint_scoring_test.dart`, `test/music_background_test.dart`. No integration tests. |
| 21 | CI/CD | ⬜ | no `.github/workflows` |

### Deferred game modes (⏸)

Built later on purpose. They show as "Soon" cards on the Play tab:
lyrics, emoji song, instrumental, reverse song, audio round, tournament.
(1v1 and multiplayer room are in progress — Phase 17.)

## Next up (in order)

1. [ ] Commit the staged dialog / "Ready?" work
2. [ ] **Phase 13 – Results screen:** per-song breakdown (hit/miss, guess time), best streak, accuracy, share
3. [ ] **Phase 4 – Profile:** avatar, favourite genres/artists
4. [ ] **Custom quiz builder** UI
5. [ ] **Phase 20 – Tests:** scoring/streak unit tests, key widget tests, backend tests
6. [ ] **Phase 21 – CI/CD:** GitHub Actions `flutter analyze` → `flutter test` → build

## Change log

| Date | Change |
|---|---|
| 2026-09-26 | Tracker created. Staged: animated dialogs, "Ready?" dialog before quiz start, loading dialogs with message. |
| 2026-09-26 | Animated music backgrounds (`lib/core/widgets/music_background.dart`): rising notes, sound wave, spinning record, equalizer bars, headphones — a different mix per screen (Home/Play/Rank/Profile tabs, quiz config, quiz play, daily challenge, auth). Stops when the system asks for reduced motion. Same motifs as the website. |
| 2026-09-26 | Animations: `QuizTypeCard` (every quiz tile on Home/Play) gets a tap ripple + sonar ring from the touch point, an equalizer that rises while pressed, an icon bop, and a pointer glow on mouse devices. Home: greeting card with drifting gradient, swaying note, live wave and letter-by-letter name; Quick Play hero with spinning record, light sweep, sonar-pulsing Play pill with rising notes, and an equalizer strip. All stop under reduced motion. Test: `test/quiz_type_card_test.dart`. |
| 2026-09-26 | Dark is the default theme (saved light/system choices still win). Animated corner watermarks matched to each icon (`AnimatedWatermark`: rings for mics, spinning records, flickering flames, beating hearts, shining trophies…) on quiz cards and Profile rank/stat/mode tiles; `LightSweep` on the rank card and Your-rank bar; podium stage lights and a sparkling trophy; aurora glows + twinkling specks in every screen background. |
| 2026-09-26 | Renamed to **Songzy** (display name on Android/iOS/web, `AppConstants.appName`); package id and Dart package stay `song_guessor`. Splash uses the `logo_one` artwork (`assets/logo/logo_splash.png`, cropped) with turning light rays, neon sonar rings and orbiting sparkles. Fixed `pubspec.yaml` asset entries (folder needs a trailing `/`). |
| 2026-09-26 | Home greeting is now `TimeOfDayHeader`: an animated sky per time of day (morning sunrise + birds, afternoon sun + clouds, evening sunset behind hills + first stars, night moon + twinkling and shooting stars) with the period and current time; switches as the hour turns. Profile name card restyled like Quick Play on shared `VinylStage` (record, light sweep, equalizer) + `SonarNotes` (rings and rising notes round the avatar). Tests: `test/time_of_day_header_test.dart`. |
| 2026-09-29 | Multiplayer backend (Phase 17) done: rooms by code, quick-match 1v1, live rounds over WebSockets, win/loss record, Multiplayer leaderboard; first backend tests (`backend/tests`, 49 passing). App screens not started. |
| 2026-09-30 | Database moved to Supabase Postgres (Mumbai) — `backend/scripts/migrate_to_supabase.sh` copies the local DB and checks row counts; backend connects through Supabase's transaction pooler (`NullPool`, no prepared-statement cache). No app/website changes; they still only talk to the backend. |
