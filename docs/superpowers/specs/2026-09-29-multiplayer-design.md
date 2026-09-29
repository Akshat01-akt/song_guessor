# Songzy 1v1 Battle & Multiplayer Room — Design

**Date:** 2026-09-29 · **Status:** awaiting review
**Branch:** `feature/multiplayer` (off `main`)
**Platforms:** Android/iOS app (Flutter), website (Next.js), shared FastAPI backend.
**Order vs. payments:** built before plans & payments and open to every user. Plan limits
(`2026-09-26-plans-payments-design.md`, "Multiplayer" row) are added when payments ships.

## 1. Goal

Players play the same quiz live against each other: a **1v1 Battle** (a random opponent via quick
match, or a friend via a code) and a **Multiplayer Room** (2–8 players via a code). Both are one room
engine; a 1v1 is a room capped at 2 players.

**Success criteria**
1. Two players — one on the app, one on the website — finish a quick-match 1v1 and see the same result.
2. A private room of 3+ players, joined by code, plays a full match and then "Play again".
3. Each player's points appear in their stats, their win/loss record and the Multiplayer leaderboard.
4. Cutting a player's network for 10 s mid-round and restoring it resumes play correctly.
5. Solo play behaves exactly as before (existing tests pass unchanged).

**Out of scope:** friends list / invites (Phase 16), spectators, tournaments, skill rating (Elo),
Streak/Lives/Speed/Progressive/Artist/Album modes in rooms (rooms are Classic only), https App Links.

## 2. Rooms

| | Private room | Quick match 1v1 |
|---|---|---|
| How to get in | Host creates it and shares a 6-character code or link | "Find opponent" queue pairs two waiting players |
| Players | 2–8 (1v1 "Challenge a friend" = private room with max 2) | exactly 2 |
| Settings | Host picks source (random / artist / genre / playlist / pack), difficulty, question count (5–20) | Fixed: random, 10 questions, mixed, Classic |
| Start | Host presses Start (needs ≥ 2 players) | Automatic once both are connected |

- **Room code:** 6 characters from `ABCDEFGHJKMNPQRSTUVWXYZ23456789` (no `0 O 1 I L`), unique among
  live rooms. Link: `songzy://room/<CODE>` (app), `/room/<CODE>` (website).
- **Game mode:** always Classic — docs/GAMEPLAY_MECHANICS.md §1 checkpoint tiers + streak multiplier.
- A pack room uses the pack's own difficulty and question count (`quiz_pack_service.generate_pack_quiz`).

## 3. Match flow

Stages: `lobby → starting → [countdown → playing → reveal] × N → finished`

1. **lobby** — players join by connecting to the room socket. The host can edit settings and Start.
2. **starting** — the server generates **one** quiz (`quiz_service.generate_quiz`, `creator_id` = host),
   creates a `matches` row and one `QuizSession` per player (`quiz_service.start_session`).
   If generation fails (e.g. not enough songs) the host gets an `error` and the room returns to lobby.
3. **countdown (3 s)** — `round_start` carries the question (clip URL, clip offset, 4 options) and
   `starts_in_ms: 3000`; clients preload the audio and show 3‑2‑1.
4. **playing (15 s + 1.5 s grace)** — players answer; others see only "✓ answered". The round closes
   when every *connected* player has answered or the window ends. Players who didn't answer get a miss.
5. **reveal (4 s)** — correct song, each player's round points, updated standings.
6. **finished** — `game_over` with final standings; the host may send `play_again` (new quiz + new
   match, same players and settings; back to step 2). Quick-match rooms offer "Find another opponent"
   instead and are closed after the game.

### Timing and response time
- The server records `clip_started_at = round_start sent + 3000 ms`.
- The client measures `response_time_ms` from when its own audio actually started.
- Server uses `rt = max(client_rt, server_elapsed − 1500)`, where `server_elapsed` = answer received −
  `clip_started_at`. Missing/negative `client_rt` → `server_elapsed`. So network lag doesn't cost
  points, but a client can't claim to be more than 1.5 s faster than the server saw.
- Answers arriving after the window + grace are rejected (`error: round_closed`); the round counts as a miss.

## 4. Protocol

Two WebSocket endpoints under `/api/v1`: `/ws/rooms/{code}` and `/ws/quick-match`.

**Auth:** the first client message must be `{"type":"auth","token":"<access JWT>"}` within 5 s, else the
server closes with code 4401. (Browsers can't set WS headers; a token in the URL would reach access logs.)

Every message is JSON with a `type`. Each type has a Pydantic model; an invalid or not-allowed message
gets `{"type":"error","code":...,"message":...}` and the connection stays open.

**Room socket, client → server**

| type | payload | who / when |
|---|---|---|
| `auth` | `token` | first message |
| `update_settings` | `settings` (same shape as `POST /rooms`) | host, lobby |
| `start` | – | host, lobby, ≥ 2 players |
| `answer` | `question_id`, `selected_song_id` (nullable), `response_time_ms` | playing, once per round |
| `play_again` | – | host, finished (private rooms) |
| `leave` | – | anyone |

**Room socket, server → client**

| type | payload |
|---|---|
| `room_state` | full snapshot: code, kind, host_id, settings, stage, players (id, name, connected, answered, score), current round (index, count, question, ms left, your answer) — sent after auth and on every reconnect |
| `player_joined` / `player_left` | player; `player_left.temporary` = true while inside the reconnect grace |
| `host_changed` | `host_id` |
| `settings_changed` | `settings` |
| `game_starting` | `question_count` |
| `round_start` | `index`, `question` (id, clip_preview_url, clip_start_offset_ms, options), `starts_in_ms`, `answer_window_ms` |
| `player_answered` | `user_id` (no choice, no correctness) |
| `round_result` | `correct_song_id`, per player `{user_id, selected_song_id, is_correct, tier, points, total}`, `standings` |
| `game_over` | `match_id`, `standings` (user_id, name, score, correct, best_streak, placement, result), `reason` (`completed` / `opponent_left` / `not_enough_players`) |
| `error` | `code`, `message` |

**Quick-match socket:** after `auth` the player is queued. Server → client: `queued`, then
`matched {room_code, opponent: {id, name}}`; the client then connects to the room socket. Closing the socket
leaves the queue. A player is never matched with themselves.

**REST**

| Method | Path | Purpose |
|---|---|---|
| POST | `/rooms` | Create a private room `{settings, max_players (2–8)}` → `{code}`. Rate limit 10/minute. |
| GET | `/rooms/{code}` | Preview: `exists`, `kind`, `player_count`, `max_players`, `settings`, `stage`, `joinable` |

## 5. Backend

### 5.1 Code layout
- `app/services/multiplayer/room_engine.py` — **pure** state machine: `apply(state, event, now) →
  (state, outbound messages, effects)`. No sockets, Redis or DB. Holds all rules: stages, validation,
  timing/clamp, placement/results, leave/reconnect/host handover.
- `app/services/multiplayer/room_hub.py` — I/O around the engine: loads/saves room state in Redis,
  publishes to the room channel, runs the per-room game loop (timers), and performs effects
  (generate quiz, start/complete sessions, submit answers, write `matches` / `match_players`).
- `app/services/multiplayer/matchmaking.py` — quick-match queue.
- `app/api/v1/endpoints/rooms.py` (REST) and `app/api/v1/endpoints/ws.py` (sockets).
- `app/schemas/multiplayer.py` — message and REST models.

### 5.2 State
**Redis** (every key expires after 30 min without activity):
- `room:{code}` — host_id, kind, max_players, settings, stage, match_id, round index, `clip_started_at`,
  per-player info (name, connected, disconnected_at, answered, score, joined_at).
- `room:{code}:events` — pub/sub channel; each socket forwards the room's events to its client.
- `room:{code}:driver` — lock (TTL 10 s, renewed every 3 s) so exactly one process runs the game loop.
  If the lock lapses (process died), the next reconnect/join starts a loop that resumes from Redis state.
- `mm:quick` — quick-match queue.

**Postgres** (one Alembic migration):
- `matches` — `id`, `room_code`, `kind` (`quick|private`), `quiz_id` (FK), `status`
  (`in_progress|finished|abandoned`), `started_at`, `finished_at`.
- `match_players` — `id`, `match_id` (FK), `user_id` (FK), `session_id` (FK `quiz_sessions`, unique),
  `score`, `placement` (nullable until finished), `result` (`win|loss|draw`, nullable until finished),
  `left_early` (bool).

### 5.3 Scoring and results (reuse, no second scoring path)
- Each answer goes through `quiz_service.submit_answer` with the clamped response time, so tiers,
  streaks and `user_answers` work exactly like solo. Misses are submitted as `selected_song_id = null`.
- At `game_over` the server calls `complete_session` for each player, with `"multiplayer"` added to the
  leaderboard modes. `leaderboard_service.rebuild_from_db` joins `match_players` to add it on rebuild.
- **Placement** by score; equal scores share a placement.
  **Result:** placement 1 alone → `win`; shared placement 1 → `draw`; everyone else → `loss`.
  A player who left early keeps earned points, gets `loss` and `left_early = true`.

### 5.4 Protecting match quizzes
- `POST /quiz-sessions/{id}/answers` and `/complete` refuse sessions linked to a match (403) — match
  answers only come through the room socket, so the response-time clamp can't be bypassed.
- The match's `quiz_id` is never sent to clients, and `GET /quizzes/{id}` and
  `POST /quizzes/{id}/sessions` return 404 for a quiz linked to a match, so no one can fetch all clips
  ahead of time or replay a match quiz solo. Questions reach clients one at a time via
  `round_start`.

### 5.5 Stats, leaderboards, history
- `GET /users/me/stats` adds `multiplayer: {games, wins, losses, draws, win_rate}`.
- `GET /leaderboards?mode=multiplayer` works through the existing board mechanics (points from match games).
- `GET /users/me/history` items add optional `match: {placement, player_count}`.

## 6. Disconnects and edge cases

| Situation | Behaviour |
|---|---|
| Socket drops | Player marked disconnected; others see "reconnecting…". Clients retry after 1, 2, 4 … s (max 30 s). |
| Reconnect within 30 s | `room_state` snapshot; play continues. Rounds missed meanwhile are misses. |
| Gone > 30 s mid-game | Counts as left (`loss`, `left_early`). If fewer than 2 active players remain, the game ends and the remaining player wins (`reason: opponent_left` in 1v1, `not_enough_players` otherwise). |
| Gone > 30 s in lobby | Removed from the room. Empty room is deleted. |
| Host leaves | Host passes to the longest-present connected player (`host_changed`); mid-game the loop keeps running. |
| Room full / game in progress | Join refused (`error: room_full` / `game_in_progress`); `GET /rooms/{code}` shows `joinable: false`. |
| Same user connects twice | Newer connection wins; the older gets `error: opened_elsewhere` and is closed. |
| Quick match, nobody for 60 s | Client shows "No one's around — keep waiting or challenge a friend?" (stays queued until they choose). |
| Quiz generation fails | `error` to host; room returns to lobby. |
| Room state expires mid-match | Match marked `abandoned`; its sessions are not completed or counted. |

## 7. Clients

Same flow on both platforms:

1. **Play tab:** "1v1 Battle" and "Multiplayer Room" cards go live (no longer "Soon").
   - 1v1 Battle → sheet: **Find opponent** / **Challenge a friend**.
   - Multiplayer Room → **Create room** / **Join with code**.
2. **Create room:** the existing quiz config flow (source → difficulty → count), Classic locked, ending
   in "Create room".
3. **Searching** (quick match): music-backdrop waiting animation, elapsed time, Cancel;
   "Opponent found: <name>" then into the room.
4. **Lobby:** big code with Copy / Share, player list (host marked), settings summary; host gets Edit
   settings + Start (enabled at ≥ 2 players); others see "Waiting for host…".
5. **Round:** the solo play UI (clip ring/timer, 4 options, keyboard shortcuts on web) plus player chips
   that tick ✓, a 3‑2‑1 countdown, and "Waiting for others…" after answering.
6. **Reveal (4 s):** correct song, round points per player, standings.
7. **Results:** podium (reused leaderboard podium), Winner / Draw / "You placed 2nd", per-player table
   (score, correct, best streak); **Play again** (host) / **Leave**; quick match: **Find another opponent**.
8. **Profile:** Multiplayer block (games, wins, losses, draws, win rate).
   **Leaderboard:** "Multiplayer" in the mode filter. **History:** "Multiplayer · 1st of 4" tag.

**App (Flutter)** — `lib/features/multiplayer/` (data / domain / presentation):
`RoomSocket` (`web_socket_channel`), `RoomNotifier` (Riverpod) turning server messages into state, the
screens above, and a go_router route `/room/:code` plus the `songzy://room/<CODE>` deep-link scheme
(Android intent filter + iOS URL type). The options grid, clip timer and clip player are extracted out of
`quiz_play_screen.dart` into shared widgets used by solo and multiplayer; solo behaviour must not change.

**Website (Next.js)** — `src/app/(app)/multiplayer/` (entry, create, join), `src/app/(game)/room/[code]/`
(lobby → rounds → results; login redirect then back), `src/lib/room/` with a `useRoom` hook around the
browser `WebSocket` and a pure reducer for server messages, and the existing `components/quiz/gameplay.tsx` pieces.

## 8. Testing

- **Backend** (first backend tests: `pytest`, `pytest-asyncio`):
  - `room_engine` unit tests — stage transitions, message validation, host-only actions, one answer per
    round, response-time clamp, placements/win/draw, leave, reconnect grace, host handover.
  - Integration — two WebSocket clients play a 2-question match against the Docker Postgres/Redis
    (separate test database, separate Redis db number) with the music catalog stubbed; asserts sessions,
    `match_players`, results and the `multiplayer` leaderboard. Plus: REST answer on a match session → 403.
- **App:** `RoomNotifier` tests fed scripted server messages; widget tests for lobby and reveal;
  all existing tests pass after the widget extraction.
- **Website:** Vitest for the room reducer; a Playwright run where two browser contexts play a full match.
- **Manual:** app vs website in one private room; quick-match 1v1 between them; 10 s network cut mid-round.
- Locally all clients share one IP for rate limits — clear `LIMITS:*` in Redis if room creation gets 429s.

## 9. Build order

1. Backend: migration, engine (+ tests), hub, sockets, REST, stats/leaderboard/history, match-quiz protection, integration test.
2. Website.
3. App.
4. Docs: `docs/features/1V1_BATTLE.md` and `docs/features/MULTIPLAYER_ROOM.md` (written from what was
   built and tested), `MOBILE_STATUS.md`, `WEBSITE_STATUS.md`, `API_REFERENCE.md`, `GAMEPLAY_MECHANICS.md`.
