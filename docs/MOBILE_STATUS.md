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
| 2 | Design system | ✅ | `lib/app/theme`, shared widgets in `lib/core/widgets`, light/dark mode |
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
| 17 | Multiplayer | ⏸ | post-MVP |
| 18 | Analytics / Crashlytics | ⬜ | no Firebase dependency yet |
| 19 | Monetization | ⏸ | post-MVP |
| 20 | Testing | 🟡 | only `test/checkpoint_scoring_test.dart`. No widget/integration tests. |
| 21 | CI/CD | ⬜ | no `.github/workflows` |

### Deferred game modes (⏸)

Built later on purpose. They show as "Soon" cards on the Play tab:
lyrics, emoji song, instrumental, reverse song, audio round, 1v1,
multiplayer room, tournament.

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
