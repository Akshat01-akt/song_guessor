# Multiplayer Website Implementation Plan (plan 2 of 3)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Website screens for 1v1 Battle and Multiplayer Room on top of the finished backend: entry page, create/join, quick-match search, live room (lobby → rounds → results), plus multiplayer stats, history and leaderboard filter.

**Architecture:** Framework-free, unit-tested logic in `src/lib/room/` (a reducer that mirrors the room from server messages, a `LiveSocket` with auth + reconnects, round timing), thin React hooks over it, and presentational components in `src/components/multiplayer/`. Same split as the solo game (`quiz-engine.ts` + `use-quiz-engine.ts` + `components/quiz/`).

**Tech Stack:** Next.js 16 (App Router, client components), React 19, TanStack Query 5, motion, Tailwind 4, Vitest 5; browser `WebSocket` and `Audio`.

**Spec:** `docs/superpowers/specs/2026-09-29-multiplayer-design.md` (§7 Clients). Protocol: `docs/API_REFERENCE.md` → "Multiplayer".

## Global Constraints

- Code lives in `website/`; read `website/AGENTS.md` (Next.js 16 differs from older versions — check `node_modules/next/dist/docs/` before using an unfamiliar API).
- Room codes: 6 characters, shown upper-case; links `/room/<CODE>`.
- Private rooms: `max_players` 8 ("Multiplayer Room") or 2 ("Challenge a friend"); question count 5–20; always Classic. Sources: random, artist, genre, playlist, pack.
- Socket auth: first message `{"type":"auth","token":<access token>}`; close 4401 → renew the token once and reconnect; 4404 or 1000 → don't reconnect; any other drop → reconnect after 1, 2, 4, 8, 16, 30 s (30 s repeats).
- Timers come from the server as durations (`starts_in_ms`, `answer_window_ms`, `ms_left`); the client converts them to local `Date.now()` times on receipt.
- `response_time_ms` = now − when this device's clip started playing (scheduled start if audio never played).
- Quick match: after 60 s with no opponent show "No one's around right now" with a "Challenge a friend" action (keep searching).
- A finished game invalidates `QUIZ_RESULT_KEYS` (stats, history, leaderboard, packs, daily).
- Every screen works at 375 px wide with no horizontal scroll, in light and dark.
- Checks per task: `cd website && npm test`, `npm run lint`; UI tasks also `npm run build`.
- After the last task: `docs/WEBSITE_STATUS.md` (W7 row, Next up, change log) and the `Web` column in `docs/API_REFERENCE.md` stay correct.

## Review Focus

1. **Answer racing the window end** — an option clicked in the same instant the local window closes must not send an answer after the round is over, and must never send twice. Test: `answer is ignored once the round is closed or already answered` (Task 4, via `canAnswer`).
2. **Reconnect mid-round** — after a dropped socket the snapshot must restore the question, remaining time and my earlier answer. Test: `room_state mid-round restores the round and my answer` (Task 2).
3. **Server closes on purpose** — after a quick match's `game_over` or a fatal error, the socket must not reconnect in a loop. Tests: `does not reconnect after a normal close` and `stops after a fatal error` (Task 3).
4. **Expired access token** — a 4401 renews once; a second 4401 ends with a clear message instead of looping. Test: `renews the token once on 4401, then gives up` (Task 3).
5. **Shared room link while logged out** — opening `/room/ABC234` logged out must come back to the room after login, and `next` must not allow off-site redirects. Test: `safeNext` (Task 5).

## Rulings baked into this plan (spec deviations, all small)

- Spec §7 "1v1 Battle → sheet": on the web, both Play-tab live cards open a `/multiplayer` page that holds the same four actions (a page suits the desktop layout; the app keeps the sheet).
- Spec §7 "host gets Edit settings": the lobby lets the host change difficulty and question count; changing the song source means creating a new room (the source pickers live on the create screen).
- Spec §8 "a Playwright run where two browser contexts play a full match": the repo has no Playwright test runner, so the end-to-end check drives one real browser (Playwright MCP) against a scripted second player over the real WebSocket API. Browsers share `localStorage`, so two users can't share one browser profile anyway.

---

### Task 1: Types, endpoints, socket URL, token renewal, meta

**Files:**
- Modify: `website/src/lib/types.ts`, `website/src/lib/endpoints.ts`, `website/src/lib/api.ts`, `website/src/lib/meta.ts`
- Test: `website/src/lib/api.test.ts`, `website/src/lib/meta.test.ts`

**Interfaces:**
- Produces types: `RoomSettings`, `RoomSourceType`, `RoomKind`, `RoomStage`, `RoomPlayer`, `RoomRound`, `Standing`, `FinalStanding`, `RoundPlayerResult`, `GameOverMessage`, `ServerMessage`, `ClientMessage`, `QuickMatchMessage`, `RoomPreview`, `MultiplayerStats`, `MatchTag`; `UserStats.multiplayer`; `QuizHistoryItem.match`; `LeaderboardMode` includes `"multiplayer"`.
- Produces: `roomApi.create(settings, maxPlayers) -> Promise<{code}>`, `roomApi.preview(code) -> Promise<RoomPreview>`; `wsUrl(path, base?) -> string`; `renewAccessToken() -> Promise<string | null>`; `LIVE_MODES.battle / LIVE_MODES.room` (`{name, tagline, icon, color}`); `ordinal(n) -> string`; `modeLabel("multiplayer") === "Multiplayer"`.

- [ ] **Step 1: Write the failing tests**

Append to `website/src/lib/api.test.ts`:
```ts
import { wsUrl } from "./api";

describe("wsUrl", () => {
  it("turns the API base into a socket URL", () => {
    expect(wsUrl("/ws/quick-match", "http://localhost:8000/api/v1")).toBe("ws://localhost:8000/api/v1/ws/quick-match");
    expect(wsUrl("/ws/rooms/ABC234", "https://api.songzy.app/api/v1")).toBe("wss://api.songzy.app/api/v1/ws/rooms/ABC234");
  });
});
```
(If `describe`/`it` aren't imported at the top of the file yet, add them to its `vitest` import.)

Append to `website/src/lib/meta.test.ts` (and add `COMING_SOON, modeLabel, ordinal` to its import from `./meta`):
```ts
describe("multiplayer meta", () => {
  it("labels the multiplayer board", () => {
    expect(modeLabel("multiplayer")).toBe("Multiplayer");
    expect(modeMeta("multiplayer").color).toBe("#7e93ad");
  });

  it("no longer lists live modes as coming soon", () => {
    expect(COMING_SOON.map((m) => m.name)).not.toContain("1v1 Battle");
    expect(COMING_SOON.map((m) => m.name)).not.toContain("Multiplayer Room");
  });
});

describe("ordinal", () => {
  it("uses English suffixes", () => {
    expect([1, 2, 3, 4, 11, 12, 13, 21, 22, 101, 111].map(ordinal)).toEqual([
      "1st", "2nd", "3rd", "4th", "11th", "12th", "13th", "21st", "22nd", "101st", "111th",
    ]);
  });
});
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd website && npm test`
Expected: FAIL — `wsUrl` / `ordinal` not exported; `modeLabel("multiplayer")` returns `"multiplayer"`.

- [ ] **Step 3: Add the types** — in `website/src/lib/types.ts`:

Change `LeaderboardMode`:
```ts
export type LeaderboardMode = "all" | QuizSourceType | GameMode | "multiplayer";
```
Add before `UserStats` and extend it:
```ts
export interface MultiplayerStats {
  games: number;
  wins: number;
  losses: number;
  draws: number;
  win_rate: number;
}
```
```ts
  modes: ModeStats[];
  multiplayer: MultiplayerStats;
}
```
Add to `QuizHistoryItem`:
```ts
  /** Set for multiplayer games. */
  match: MatchTag | null;
```
and before it:
```ts
export interface MatchTag {
  placement: number | null;
  player_count: number;
}
```
Append at the end of the file:
```ts
// --- Multiplayer — docs/API_REFERENCE.md "Multiplayer" ---

export type RoomSourceType = "random" | "artist" | "genre" | "playlist" | "pack";
export type RoomKind = "private" | "quick";
export type RoomStage = "lobby" | "starting" | "countdown" | "playing" | "reveal" | "finished";

export interface RoomSettings {
  source_type: RoomSourceType;
  difficulty: Difficulty;
  question_count: number;
  provider_artist_ids?: string[];
  genre_names?: string[];
  playlist_ids?: string[];
  pack_id?: string | null;
}

export interface RoomPlayer {
  user_id: string;
  name: string;
  connected: boolean;
  left: boolean;
  answered: boolean;
  score: number;
}

export interface RoomRound {
  index: number;
  count: number;
  question: QuizQuestion;
  starts_in_ms: number;
  ms_left: number;
  answered: boolean;
  your_answer: string | null;
}

export interface Standing {
  user_id: string;
  name: string;
  score: number;
}

export interface FinalStanding extends Standing {
  correct: number;
  best_streak: number;
  placement: number;
  result: "win" | "loss" | "draw";
}

export interface RoundPlayerResult {
  user_id: string;
  selected_song_id: string | null;
  is_correct: boolean;
  tier: number | null;
  points: number;
  total: number;
}

export interface GameOverMessage {
  type: "game_over";
  match_id: string;
  reason: "completed" | "opponent_left" | "not_enough_players";
  standings: FinalStanding[];
}

export type ServerMessage =
  | {
      type: "room_state";
      code: string;
      kind: RoomKind;
      host_id: string;
      max_players: number;
      settings: RoomSettings;
      stage: RoomStage;
      you: string;
      players: RoomPlayer[];
      round: RoomRound | null;
      game_over: GameOverMessage | null;
    }
  | { type: "player_joined"; player: RoomPlayer }
  | { type: "player_left"; user_id: string; temporary: boolean }
  | { type: "host_changed"; host_id: string }
  | { type: "settings_changed"; settings: RoomSettings }
  | { type: "game_starting"; question_count: number | null }
  | { type: "round_start"; index: number; count: number; question: QuizQuestion; starts_in_ms: number; answer_window_ms: number }
  | { type: "player_answered"; user_id: string }
  | { type: "round_result"; index: number; correct_song_id: string; results: RoundPlayerResult[]; standings: Standing[] }
  | GameOverMessage
  | { type: "error"; code: string; message: string };

export type ClientMessage =
  | { type: "update_settings"; settings: RoomSettings }
  | { type: "start" }
  | { type: "answer"; question_id: string; selected_song_id: string | null; response_time_ms: number }
  | { type: "play_again" }
  | { type: "leave" };

export type QuickMatchMessage =
  | { type: "queued" }
  | { type: "matched"; room_code: string; opponent: { id: string; name: string } }
  | { type: "error"; code: string; message: string };

export interface RoomPreview {
  exists: boolean;
  kind: RoomKind | null;
  player_count: number;
  max_players: number | null;
  settings: RoomSettings | null;
  stage: RoomStage | null;
  joinable: boolean;
}
```

- [ ] **Step 4: Endpoints** — in `website/src/lib/endpoints.ts` add `RoomPreview, RoomSettings` to the type import and append:
```ts
export const roomApi = {
  create: (settings: RoomSettings, maxPlayers: number) =>
    api<{ code: string }>("/rooms", { method: "POST", body: { settings, max_players: maxPlayers } }),
  preview: (code: string) => api<RoomPreview>(`/rooms/${encodeURIComponent(code)}`),
};
```

- [ ] **Step 5: Socket URL and token renewal** — in `website/src/lib/api.ts`, replace the two refresh lines inside `api()`:
```ts
      refreshing ??= refreshAccessToken().finally(() => (refreshing = null));
      const fresh = await refreshing;
```
with
```ts
      const fresh = await renewAccessToken();
```
and add after `refreshAccessToken`:
```ts
/** A new access token (shared with any refresh already running); null once the session is over. */
export function renewAccessToken(): Promise<string | null> {
  refreshing ??= refreshAccessToken().finally(() => (refreshing = null));
  return refreshing;
}

/** Socket URL for a backend path: http→ws, https→wss. */
export function wsUrl(path: string, base = API_URL): string {
  return base.replace(/^http/, "ws") + path;
}
```

- [ ] **Step 6: Meta** — in `website/src/lib/meta.ts`:
- Remove the `1v1 Battle` and `Multiplayer Room` entries from `COMING_SOON` (`Swords` and `Users` stay imported — used below).
- Add after `SOURCES`:
```ts
/** The two live ways to play (spec: docs/superpowers/specs/2026-09-29-multiplayer-design.md). */
export const LIVE_MODES = {
  battle: { name: "1v1 Battle", tagline: "Same songs, head to head", icon: Swords, color: "#c27f64" },
  room: { name: "Multiplayer Room", tagline: "Play live with up to 8 friends", icon: Users, color: "#7e93ad" },
} satisfies Record<string, Meta>;

const MULTIPLAYER_BOARD = { name: "Multiplayer", icon: Users, color: LIVE_MODES.room.color };
```
- In `modeLabel`, before the final return: `if (key === "multiplayer") return MULTIPLAYER_BOARD.name;`
- In `modeMeta`, first line: `if (key === "multiplayer") return MULTIPLAYER_BOARD;`
- Append:
```ts
/** 1 → "1st", 12 → "12th", 22 → "22nd". */
export function ordinal(n: number): string {
  const suffixes = ["th", "st", "nd", "rd"];
  const v = n % 100;
  return n + (suffixes[(v - 20) % 10] ?? suffixes[v] ?? suffixes[0]);
}
```

- [ ] **Step 7: Run tests, lint**

Run: `cd website && npm test && npm run lint`
Expected: all pass, no lint errors.

- [ ] **Step 8: Commit**
```bash
git add website/src/lib
git commit -m "Website: multiplayer types, room endpoints, socket URL, live-mode meta"
```

---

### Task 2: Room state reducer

**Files:**
- Create: `website/src/lib/room/room-state.ts`, `website/src/lib/room/room-state.test.ts`

**Interfaces:**
- Consumes: `ServerMessage`, `RoomPlayer`, … (Task 1).
- Produces: `FATAL_ERRORS: Set<string>`, `LiveRound`, `RoomView`, `Connection = "connecting" | "open" | "reconnecting"`, `RoomState`, `initialRoomState`, `RoomAction`, `roomReducer(state, action) -> RoomState`.
  - `LiveRound = { index, count, question, clipStartsAt, closesAt, myAnswer, answered, result: {correctSongId, results} | null }` (times are local `Date.now()` values).
  - `RoomView = { code, kind, hostId, maxPlayers, settings, stage, you, players, round, standings, gameOver }`.
  - Actions: `{type:"server", message, now}`, `{type:"connection", connection}`, `{type:"fatal", code, message}`, `{type:"answered", songId}`.

- [ ] **Step 1: Write the failing tests** — `website/src/lib/room/room-state.test.ts`:
```ts
import { describe, expect, it } from "vitest";
import type { QuizQuestion, RoomPlayer, ServerMessage } from "../types";
import { initialRoomState, roomReducer, type RoomState } from "./room-state";

const question: QuizQuestion = {
  id: "q1",
  position: 0,
  clip_preview_url: "https://example.com/1.m4a",
  clip_start_offset_ms: 0,
  options: ["s1", "s2", "s3", "s4"].map((id) => ({ id, title: id, artist_name: null, album: null, artwork_url: null })),
};
const player = (user_id: string, extra: Partial<RoomPlayer> = {}): RoomPlayer => ({
  user_id, name: user_id.toUpperCase(), connected: true, left: false, answered: false, score: 0, ...extra,
});
const snapshot = (extra: Partial<Extract<ServerMessage, { type: "room_state" }>> = {}): ServerMessage => ({
  type: "room_state", code: "ABC234", kind: "private", host_id: "a", max_players: 8,
  settings: { source_type: "random", difficulty: "easy", question_count: 5 },
  stage: "lobby", you: "a", players: [player("a"), player("b")], round: null, game_over: null, ...extra,
});
const server = (state: RoomState, message: ServerMessage, now = 1000) => roomReducer(state, { type: "server", message, now });
const inLobby = () => server(initialRoomState, snapshot());

describe("roomReducer", () => {
  it("builds the room from the snapshot and marks the connection open", () => {
    const state = inLobby();
    expect(state.connection).toBe("open");
    expect(state.room?.code).toBe("ABC234");
    expect(state.room?.players.map((p) => p.user_id)).toEqual(["a", "b"]);
  });

  it("room_state mid-round restores the round and my answer", () => {
    const state = server(initialRoomState, snapshot({
      stage: "playing",
      round: { index: 2, count: 5, question, starts_in_ms: 0, ms_left: 9000, answered: true, your_answer: "s3" },
    }), 50_000);
    expect(state.room?.round).toMatchObject({ index: 2, clipStartsAt: 50_000, closesAt: 59_000, myAnswer: "s3", answered: true, result: null });
  });

  it("tracks players joining, reconnecting and leaving", () => {
    let state = server(inLobby(), { type: "player_joined", player: player("c") });
    state = server(state, { type: "player_left", user_id: "b", temporary: true });
    expect(state.room?.players.find((p) => p.user_id === "b")?.connected).toBe(false);
    state = server(state, { type: "player_joined", player: player("b") });
    expect(state.room?.players.map((p) => p.user_id)).toEqual(["a", "b", "c"]);
    state = server(state, { type: "player_left", user_id: "c", temporary: false });
    expect(state.room?.players.map((p) => p.user_id)).toEqual(["a", "b"]); // lobby: gone
  });

  it("marks a player who leaves mid-game as left instead of removing them", () => {
    let state = server(inLobby(), { type: "game_starting", question_count: 5 });
    state = server(state, { type: "player_left", user_id: "b", temporary: false });
    expect(state.room?.players.find((p) => p.user_id === "b")).toMatchObject({ left: true, connected: false });
  });

  it("runs a round: start, answers, result", () => {
    let state = server(inLobby(), { type: "game_starting", question_count: 5 });
    expect(state.room?.stage).toBe("starting");
    state = server(state, { type: "round_start", index: 0, count: 5, question, starts_in_ms: 3000, answer_window_ms: 15000 }, 10_000);
    expect(state.room?.round).toMatchObject({ clipStartsAt: 13_000, closesAt: 28_000, answered: false });
    state = roomReducer(state, { type: "answered", songId: "s2" });
    state = server(state, { type: "player_answered", user_id: "a" });
    state = server(state, { type: "player_answered", user_id: "b" });
    expect(state.room?.round).toMatchObject({ myAnswer: "s2", answered: true });
    expect(state.room?.players.every((p) => p.answered)).toBe(true);
    state = server(state, {
      type: "round_result", index: 0, correct_song_id: "s2",
      results: [
        { user_id: "a", selected_song_id: "s2", is_correct: true, tier: 1, points: 100, total: 100 },
        { user_id: "b", selected_song_id: null, is_correct: false, tier: null, points: 0, total: 0 },
      ],
      standings: [{ user_id: "a", name: "A", score: 100 }, { user_id: "b", name: "B", score: 0 }],
    });
    expect(state.room?.stage).toBe("reveal");
    expect(state.room?.round?.result?.correctSongId).toBe("s2");
    expect(state.room?.players.find((p) => p.user_id === "a")?.score).toBe(100);
    state = server(state, { type: "round_start", index: 1, count: 5, question: { ...question, id: "q2" }, starts_in_ms: 3000, answer_window_ms: 15000 });
    expect(state.room?.players.every((p) => !p.answered)).toBe(true);
    expect(state.room?.round).toMatchObject({ index: 1, myAnswer: null, result: null });
  });

  it("finishes with the final standings", () => {
    const state = server(inLobby(), {
      type: "game_over", match_id: "m1", reason: "completed",
      standings: [
        { user_id: "a", name: "A", score: 300, correct: 3, best_streak: 3, placement: 1, result: "win" },
        { user_id: "b", name: "B", score: 100, correct: 1, best_streak: 1, placement: 2, result: "loss" },
      ],
    });
    expect(state.room?.stage).toBe("finished");
    expect(state.room?.gameOver?.standings[0].result).toBe("win");
    expect(state.room?.players.find((p) => p.user_id === "a")?.score).toBe(300);
  });

  it("follows host and settings changes", () => {
    let state = server(inLobby(), { type: "host_changed", host_id: "b" });
    state = server(state, { type: "settings_changed", settings: { source_type: "genre", difficulty: "hard", question_count: 10, genre_names: ["Rock"] } });
    expect(state.room?.hostId).toBe("b");
    expect(state.room?.settings.genre_names).toEqual(["Rock"]);
  });

  it("splits fatal errors from notices", () => {
    const fatal = server(initialRoomState, { type: "error", code: "room_full", message: "This room is full" });
    expect(fatal.fatal).toEqual({ code: "room_full", message: "This room is full" });
    let state = server(inLobby(), { type: "game_starting", question_count: 5 });
    state = server(state, { type: "error", code: "quiz_failed", message: "Not enough songs" });
    expect(state.fatal).toBeNull();
    expect(state.notice).toMatchObject({ code: "quiz_failed", id: 1 });
    expect(state.room?.stage).toBe("lobby");
    state = server(state, { type: "error", code: "not_host", message: "Only the host can do that" });
    expect(state.notice?.id).toBe(2);
  });
});
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd website && npm test`
Expected: FAIL — cannot resolve `./room-state`.

- [ ] **Step 3: Write the reducer** — `website/src/lib/room/room-state.ts`:
```ts
import type { GameOverMessage, QuizQuestion, RoomKind, RoomPlayer, RoomSettings, RoomStage, RoundPlayerResult, ServerMessage, Standing } from "../types";

// Client mirror of one live room, built only from server messages
// (docs/API_REFERENCE.md "Multiplayer"). The server sends durations, never
// clock times; they become local Date.now() values here, on receipt.

/** Errors after which the server closes the socket and there's nothing to retry. */
export const FATAL_ERRORS = new Set([
  "room_not_found",
  "room_full",
  "game_in_progress",
  "not_invited",
  "left_match",
  "opened_elsewhere",
  "opponent_left",
]);

export interface LiveRound {
  index: number;
  count: number;
  question: QuizQuestion;
  /** When the clip starts / answers stop being accepted, on this device's clock. */
  clipStartsAt: number;
  closesAt: number;
  myAnswer: string | null;
  answered: boolean;
  result: { correctSongId: string; results: RoundPlayerResult[] } | null;
}

export interface RoomView {
  code: string;
  kind: RoomKind;
  hostId: string;
  maxPlayers: number;
  settings: RoomSettings;
  stage: RoomStage;
  you: string;
  players: RoomPlayer[];
  round: LiveRound | null;
  standings: Standing[];
  gameOver: GameOverMessage | null;
}

export type Connection = "connecting" | "open" | "reconnecting";

export interface RoomState {
  connection: Connection;
  room: RoomView | null;
  /** The session is over (room gone or full, opened elsewhere…). */
  fatal: { code: string; message: string } | null;
  /** Latest non-fatal error, e.g. quiz_failed — `id` changes each time so it can be toasted once. */
  notice: { code: string; message: string; id: number } | null;
}

export const initialRoomState: RoomState = { connection: "connecting", room: null, fatal: null, notice: null };

export type RoomAction =
  | { type: "server"; message: ServerMessage; now: number }
  | { type: "connection"; connection: Connection }
  | { type: "fatal"; code: string; message: string }
  /** My own answer, shown straight away (the server only confirms "answered"). */
  | { type: "answered"; songId: string | null };

export function roomReducer(state: RoomState, action: RoomAction): RoomState {
  switch (action.type) {
    case "connection":
      return { ...state, connection: action.connection };
    case "fatal":
      return { ...state, fatal: { code: action.code, message: action.message } };
    case "answered":
      return withRoom(state, (room) => (room.round ? { ...room, round: { ...room.round, myAnswer: action.songId, answered: true } } : room));
    case "server":
      return onServer(state, action.message, action.now);
  }
}

function withRoom(state: RoomState, update: (room: RoomView) => RoomView): RoomState {
  return state.room ? { ...state, room: update(state.room) } : state;
}

function onServer(state: RoomState, msg: ServerMessage, now: number): RoomState {
  if (msg.type === "room_state") {
    const round: LiveRound | null = msg.round && {
      index: msg.round.index,
      count: msg.round.count,
      question: msg.round.question,
      clipStartsAt: now + msg.round.starts_in_ms,
      closesAt: now + msg.round.ms_left,
      myAnswer: msg.round.your_answer,
      answered: msg.round.answered,
      result: null,
    };
    return {
      ...state,
      connection: "open",
      room: {
        code: msg.code,
        kind: msg.kind,
        hostId: msg.host_id,
        maxPlayers: msg.max_players,
        settings: msg.settings,
        stage: msg.stage,
        you: msg.you,
        players: msg.players,
        round,
        standings: standingsOf(msg.players),
        gameOver: msg.game_over,
      },
    };
  }
  if (msg.type === "error") {
    if (FATAL_ERRORS.has(msg.code)) return { ...state, fatal: { code: msg.code, message: msg.message } };
    const notice = { code: msg.code, message: msg.message, id: (state.notice?.id ?? 0) + 1 };
    return withRoom({ ...state, notice }, (room) => (msg.code === "quiz_failed" ? { ...room, stage: "lobby" } : room));
  }
  return withRoom(state, (room) => applyToRoom(room, msg, now));
}

function applyToRoom(room: RoomView, msg: ServerMessage, now: number): RoomView {
  switch (msg.type) {
    case "player_joined": {
      const known = room.players.some((p) => p.user_id === msg.player.user_id);
      const players = known ? room.players.map((p) => (p.user_id === msg.player.user_id ? msg.player : p)) : [...room.players, msg.player];
      return { ...room, players };
    }
    case "player_left":
      if (msg.temporary) return { ...room, players: patch(room.players, msg.user_id, { connected: false }) };
      if (room.stage === "lobby" || room.stage === "finished") return { ...room, players: room.players.filter((p) => p.user_id !== msg.user_id) };
      return { ...room, players: patch(room.players, msg.user_id, { connected: false, left: true }) };
    case "host_changed":
      return { ...room, hostId: msg.host_id };
    case "settings_changed":
      return { ...room, settings: msg.settings };
    case "game_starting":
      return {
        ...room,
        stage: "starting",
        round: null,
        gameOver: null,
        standings: [],
        players: room.players.map((p) => ({ ...p, score: 0, answered: false, left: false })),
      };
    case "round_start":
      return {
        ...room,
        stage: "countdown",
        players: room.players.map((p) => ({ ...p, answered: false })),
        round: {
          index: msg.index,
          count: msg.count,
          question: msg.question,
          clipStartsAt: now + msg.starts_in_ms,
          closesAt: now + msg.starts_in_ms + msg.answer_window_ms,
          myAnswer: null,
          answered: false,
          result: null,
        },
      };
    case "player_answered":
      return {
        ...room,
        players: patch(room.players, msg.user_id, { answered: true }),
        round: room.round && msg.user_id === room.you ? { ...room.round, answered: true } : room.round,
      };
    case "round_result": {
      const totals = new Map(msg.results.map((r) => [r.user_id, r.total]));
      return {
        ...room,
        stage: "reveal",
        standings: msg.standings,
        players: room.players.map((p) => ({ ...p, score: totals.get(p.user_id) ?? p.score })),
        round: room.round && { ...room.round, result: { correctSongId: msg.correct_song_id, results: msg.results } },
      };
    }
    case "game_over": {
      const scores = new Map(msg.standings.map((s) => [s.user_id, s.score]));
      return {
        ...room,
        stage: "finished",
        gameOver: msg,
        standings: msg.standings,
        players: room.players.map((p) => ({ ...p, score: scores.get(p.user_id) ?? p.score })),
      };
    }
    default:
      return room;
  }
}

const patch = (players: RoomPlayer[], userId: string, change: Partial<RoomPlayer>) =>
  players.map((p) => (p.user_id === userId ? { ...p, ...change } : p));

const standingsOf = (players: RoomPlayer[]): Standing[] =>
  [...players].sort((a, b) => b.score - a.score).map(({ user_id, name, score }) => ({ user_id, name, score }));
```

- [ ] **Step 4: Run tests and lint** — `cd website && npm test && npm run lint` → all pass.

- [ ] **Step 5: Commit**
```bash
git add website/src/lib/room
git commit -m "Website: room state reducer for live multiplayer"
```

---

### Task 3: LiveSocket (auth handshake + reconnects)

**Files:**
- Create: `website/src/lib/room/live-socket.ts`, `website/src/lib/room/live-socket.test.ts`

**Interfaces:**
- Consumes: `FATAL_ERRORS`, `Connection` (Task 2), `ClientMessage` (Task 1).
- Produces: `SocketLike`, `BACKOFF_MS`, `LiveSocketOptions<M>`, `class LiveSocket<M extends {type: string}>` with `start()`, `send(message: ClientMessage)`, `stop()`.

- [ ] **Step 1: Write the failing tests** — `website/src/lib/room/live-socket.test.ts`:
```ts
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { BACKOFF_MS, LiveSocket, type SocketLike } from "./live-socket";

class FakeSocket implements SocketLike {
  sent: string[] = [];
  closedWith: number | null = null;
  onopen: (() => void) | null = null;
  onmessage: ((event: { data: string }) => void) | null = null;
  onclose: ((event: { code: number }) => void) | null = null;
  send(data: string) {
    this.sent.push(data);
  }
  close(code = 1000) {
    this.closedWith = code;
  }
  // server side
  accept() {
    this.onopen?.();
  }
  push(message: object) {
    this.onmessage?.({ data: JSON.stringify(message) });
  }
  drop(code: number) {
    this.onclose?.({ code });
  }
}

function setup(renewed: Array<string | null> = []) {
  const sockets: FakeSocket[] = [];
  const messages: object[] = [];
  const connections: string[] = [];
  const fatal: string[] = [];
  let token = "t1";
  const socket = new LiveSocket<{ type: string }>({
    url: "ws://x/ws/rooms/ABC234",
    token: () => token,
    renewToken: async () => {
      const next = renewed.shift() ?? null;
      if (next) token = next;
      return next;
    },
    onMessage: (m) => messages.push(m),
    onConnection: (c) => connections.push(c),
    onFatal: (code) => fatal.push(code),
    connect: () => {
      const s = new FakeSocket();
      sockets.push(s);
      return s;
    },
  });
  socket.start();
  return { socket, sockets, messages, connections, fatal };
}

const auth = (s: FakeSocket) => JSON.parse(s.sent[0]);

describe("LiveSocket", () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it("authenticates first and reports the connection open on the first message", () => {
    const { sockets, messages, connections } = setup();
    sockets[0].accept();
    expect(auth(sockets[0])).toEqual({ type: "auth", token: "t1" });
    sockets[0].push({ type: "room_state" });
    expect(connections).toEqual(["open"]);
    expect(messages).toEqual([{ type: "room_state" }]);
  });

  it("only sends once authenticated", () => {
    const { socket, sockets } = setup();
    socket.send({ type: "start" });
    sockets[0].accept();
    expect(sockets[0].sent).toHaveLength(1); // just the auth message
    sockets[0].push({ type: "room_state" });
    socket.send({ type: "start" });
    expect(JSON.parse(sockets[0].sent[1])).toEqual({ type: "start" });
  });

  it("reconnects with backoff after a dropped connection", () => {
    const { sockets, connections } = setup();
    sockets[0].accept();
    sockets[0].push({ type: "room_state" });
    sockets[0].drop(1006);
    expect(connections.at(-1)).toBe("reconnecting");
    vi.advanceTimersByTime(BACKOFF_MS[0] - 1);
    expect(sockets).toHaveLength(1);
    vi.advanceTimersByTime(1);
    expect(sockets).toHaveLength(2);
    sockets[1].drop(1006); // never connected: next delay grows
    vi.advanceTimersByTime(BACKOFF_MS[1]);
    expect(sockets).toHaveLength(3);
    sockets[2].accept();
    sockets[2].push({ type: "room_state" });
    sockets[2].drop(1006); // connected again: delay resets
    vi.advanceTimersByTime(BACKOFF_MS[0]);
    expect(sockets).toHaveLength(4);
  });

  it("does not reconnect after a normal close", () => {
    const { sockets } = setup();
    sockets[0].accept();
    sockets[0].push({ type: "game_over" });
    sockets[0].drop(1000);
    vi.advanceTimersByTime(60_000);
    expect(sockets).toHaveLength(1);
  });

  it("stops after a fatal error", () => {
    const { sockets, messages } = setup();
    sockets[0].accept();
    sockets[0].push({ type: "error", code: "room_full", message: "This room is full" });
    sockets[0].drop(1006);
    vi.advanceTimersByTime(60_000);
    expect(sockets).toHaveLength(1);
    expect(messages).toHaveLength(1);
  });

  it("renews the token once on 4401, then gives up", async () => {
    const { sockets, fatal } = setup(["t2"]);
    sockets[0].accept();
    sockets[0].drop(4401);
    await vi.waitFor(() => expect(sockets).toHaveLength(2));
    sockets[1].accept();
    expect(auth(sockets[1]).token).toBe("t2");
    sockets[1].drop(4401);
    await vi.waitFor(() => expect(fatal).toEqual(["unauthorized"]));
    expect(sockets).toHaveLength(2);
  });

  it("stop() closes the socket and cancels a pending reconnect", () => {
    const { socket, sockets } = setup();
    sockets[0].accept();
    sockets[0].drop(1006);
    socket.stop();
    vi.advanceTimersByTime(60_000);
    expect(sockets).toHaveLength(1);
  });
});
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd website && npm test`
Expected: FAIL — cannot resolve `./live-socket`.

- [ ] **Step 3: Write the socket** — `website/src/lib/room/live-socket.ts`:
```ts
import type { ClientMessage } from "../types";
import { FATAL_ERRORS, type Connection } from "./room-state";

// One live socket (room or quick match): the server's auth handshake plus
// automatic reconnects. Framework-free so it can be tested with a fake socket.

export interface SocketLike {
  send(data: string): void;
  close(code?: number): void;
  onopen: (() => void) | null;
  onmessage: ((event: { data: string }) => void) | null;
  onclose: ((event: { code: number }) => void) | null;
}

/** Waits before each retry after an unexpected drop; the last one repeats. */
export const BACKOFF_MS = [1000, 2000, 4000, 8000, 16000, 30000];

const CLOSE_NORMAL = 1000; // the server ended it on purpose (left, finished quick match, fatal error)
const CLOSE_UNAUTHORIZED = 4401;
const CLOSE_NOT_FOUND = 4404;

export interface LiveSocketOptions<M> {
  url: string;
  token: () => string | null;
  renewToken: () => Promise<string | null>;
  onMessage: (message: M) => void;
  onConnection: (connection: Connection) => void;
  onFatal: (code: string, message: string) => void;
  connect?: (url: string) => SocketLike;
}

export class LiveSocket<M extends { type: string }> {
  private ws: SocketLike | null = null;
  /** The server answered the auth message, so sends are accepted. */
  private ready = false;
  private attempt = 0;
  private renewed = false;
  private stopped = false;
  private retry: ReturnType<typeof setTimeout> | null = null;

  constructor(private readonly options: LiveSocketOptions<M>) {}

  start() {
    this.open();
  }

  /** Dropped while (re)connecting — the snapshot after reconnecting shows where things stand. */
  send(message: ClientMessage) {
    if (this.ready) this.ws?.send(JSON.stringify(message));
  }

  stop() {
    this.stopped = true;
    if (this.retry) clearTimeout(this.retry);
    const ws = this.ws;
    this.ws = null;
    ws?.close(CLOSE_NORMAL);
  }

  private open() {
    const connect = this.options.connect ?? ((url: string) => new WebSocket(url) as unknown as SocketLike);
    const ws = connect(this.options.url);
    this.ws = ws;
    this.ready = false;

    ws.onopen = () => ws.send(JSON.stringify({ type: "auth", token: this.options.token() ?? "" }));

    ws.onmessage = (event) => {
      if (this.ws !== ws) return;
      const message = JSON.parse(event.data) as M;
      if (!this.ready) {
        this.ready = true;
        this.attempt = 0;
        this.renewed = false;
        this.options.onConnection("open");
      }
      if (message.type === "error" && FATAL_ERRORS.has((message as unknown as { code: string }).code)) this.stopped = true;
      this.options.onMessage(message);
    };

    ws.onclose = (event) => {
      if (this.ws !== ws) return; // an older socket
      this.ws = null;
      this.ready = false;
      if (this.stopped || event.code === CLOSE_NORMAL || event.code === CLOSE_NOT_FOUND) return;
      if (event.code === CLOSE_UNAUTHORIZED) {
        void this.reauthenticate();
        return;
      }
      this.options.onConnection("reconnecting");
      const delay = BACKOFF_MS[Math.min(this.attempt, BACKOFF_MS.length - 1)];
      this.attempt += 1;
      this.retry = setTimeout(() => this.open(), delay);
    };
  }

  private async reauthenticate() {
    const token = this.renewed ? null : await this.options.renewToken();
    this.renewed = true;
    if (this.stopped) return;
    if (token) {
      this.open();
    } else {
      this.stopped = true;
      this.options.onFatal("unauthorized", "Your session has ended — log in again.");
    }
  }
}
```

- [ ] **Step 4: Run tests and lint** — `cd website && npm test && npm run lint` → all pass.

- [ ] **Step 5: Commit**
```bash
git add website/src/lib/room
git commit -m "Website: LiveSocket with auth handshake and reconnects"
```

---

### Task 4: Round timing

**Files:**
- Create: `website/src/lib/room/round-timing.ts`, `website/src/lib/room/round-timing.test.ts`

**Interfaces:**
- Consumes: `previewPoints` (`lib/scoring.ts`), `LiveRound` (Task 2).
- Produces: `RoundPhase = "countdown" | "playing" | "closed"`, `roundPhase(round, now)`, `countdownSeconds(round, now)`, `secondsLeft(round, now)`, `pointsNow(round, difficulty, now)`, `responseTimeMs(round, audioStartedAt, now)`, `canAnswer(round, now)`.

- [ ] **Step 1: Write the failing tests** — `website/src/lib/room/round-timing.test.ts`:
```ts
import { describe, expect, it } from "vitest";
import type { LiveRound } from "./room-state";
import { canAnswer, countdownSeconds, pointsNow, responseTimeMs, roundPhase, secondsLeft } from "./round-timing";

const round = (extra: Partial<LiveRound> = {}): LiveRound => ({
  index: 0,
  count: 5,
  question: { id: "q", position: 0, clip_preview_url: "u", clip_start_offset_ms: 0, options: [] },
  clipStartsAt: 10_000,
  closesAt: 25_000,
  myAnswer: null,
  answered: false,
  result: null,
  ...extra,
});

describe("round timing", () => {
  it("knows the phase", () => {
    expect(roundPhase(round(), 9_999)).toBe("countdown");
    expect(roundPhase(round(), 10_000)).toBe("playing");
    expect(roundPhase(round(), 25_000)).toBe("closed");
  });

  it("counts down and counts the seconds left", () => {
    expect(countdownSeconds(round(), 7_500)).toBe(3);
    expect(countdownSeconds(round(), 10_500)).toBe(0);
    expect(secondsLeft(round(), 10_000)).toBe(15);
    expect(secondsLeft(round(), 24_100)).toBe(1);
    expect(secondsLeft(round(), 30_000)).toBe(0);
  });

  it("drops the points at each checkpoint (classic, easy)", () => {
    expect(pointsNow(round(), "easy", 11_000)).toBe(100);
    expect(pointsNow(round(), "easy", 14_000)).toBe(85);
    expect(pointsNow(round(), "easy", 26_000)).toBe(0);
    expect(pointsNow(round(), "easy", 5_000)).toBe(100); // countdown: full points ahead
  });

  it("measures the guess from when this device's audio started", () => {
    expect(responseTimeMs(round(), 10_400, 12_000)).toBe(1_600);
    expect(responseTimeMs(round(), null, 12_000)).toBe(2_000);
    expect(responseTimeMs(round(), 10_400, 10_000)).toBe(0);
  });

  it("answer is ignored once the round is closed or already answered", () => {
    expect(canAnswer(round(), 9_000)).toBe(false);
    expect(canAnswer(round(), 12_000)).toBe(true);
    expect(canAnswer(round(), 25_000)).toBe(false);
    expect(canAnswer(round({ answered: true }), 12_000)).toBe(false);
    expect(canAnswer(round({ result: { correctSongId: "s", results: [] } }), 12_000)).toBe(false);
  });
});
```

- [ ] **Step 2: Run to verify they fail** — `cd website && npm test` → FAIL, cannot resolve `./round-timing`.

- [ ] **Step 3: Write it** — `website/src/lib/room/round-timing.ts`:
```ts
import { previewPoints } from "../scoring";
import type { Difficulty } from "../types";
import type { LiveRound } from "./room-state";

// Where a live round is on this device's clock. Multiplayer is Classic scored
// on real time: the clip plays straight through and the points drop at each
// checkpoint (docs/GAMEPLAY_MECHANICS.md §1, §8).

export type RoundPhase = "countdown" | "playing" | "closed";

export function roundPhase(round: LiveRound, now: number): RoundPhase {
  if (now < round.clipStartsAt) return "countdown";
  return now < round.closesAt ? "playing" : "closed";
}

export const countdownSeconds = (round: LiveRound, now: number) => Math.max(0, Math.ceil((round.clipStartsAt - now) / 1000));

export const secondsLeft = (round: LiveRound, now: number) => Math.max(0, Math.ceil((round.closesAt - now) / 1000));

/** Points for a right answer right now, before any streak bonus. */
export function pointsNow(round: LiveRound, difficulty: Difficulty, now: number): number {
  return previewPoints({
    difficulty,
    clipStartOffsetMs: round.question.clip_start_offset_ms,
    elapsedMs: Math.max(0, now - round.clipStartsAt),
    currentStreak: 0,
    gameMode: "classic",
  });
}

/** Guess time from when this device's clip actually started (the scheduled start if it never played). */
export const responseTimeMs = (round: LiveRound, audioStartedAt: number | null, now: number) =>
  Math.max(0, Math.round(now - (audioStartedAt ?? round.clipStartsAt)));

export const canAnswer = (round: LiveRound, now: number) => roundPhase(round, now) === "playing" && !round.answered && !round.result;
```

- [ ] **Step 4: Run tests and lint** — `cd website && npm test && npm run lint` → all pass.

- [ ] **Step 5: Commit**
```bash
git add website/src/lib/room
git commit -m "Website: live round timing helpers"
```

---

### Task 5: Come back to the room after logging in

**Files:**
- Create: `website/src/lib/redirect.ts`, `website/src/lib/redirect.test.ts`
- Modify: `website/src/components/require-auth.tsx`, `website/src/app/(auth)/layout.tsx`

**Interfaces:**
- Produces: `safeNext(next: string | null) -> string` (a same-site path, else `"/"`).

- [ ] **Step 1: Write the failing test** — `website/src/lib/redirect.test.ts`:
```ts
import { describe, expect, it } from "vitest";
import { safeNext } from "./redirect";

describe("safeNext", () => {
  it("keeps same-site paths", () => {
    expect(safeNext("/room/ABC234")).toBe("/room/ABC234");
  });
  it("falls back to home for anything else", () => {
    expect(safeNext(null)).toBe("/");
    expect(safeNext("")).toBe("/");
    expect(safeNext("https://evil.example")).toBe("/");
    expect(safeNext("//evil.example")).toBe("/");
    expect(safeNext("/\\evil.example")).toBe("/");
  });
});
```

- [ ] **Step 2: Run to verify it fails** — `cd website && npm test` → FAIL, cannot resolve `./redirect`.

- [ ] **Step 3: Implement**

`website/src/lib/redirect.ts`:
```ts
/** Where to go after logging in: only a path on this site (no "//host" or "/\host" tricks). */
export function safeNext(next: string | null): string {
  return next && next.startsWith("/") && !next.startsWith("//") && !next.startsWith("/\\") ? next : "/";
}
```

`website/src/components/require-auth.tsx` — import `usePathname` alongside `useRouter`, and replace the effect:
```tsx
  const pathname = usePathname();

  useEffect(() => {
    // Remember the page (e.g. a shared room link) so login can come back to it.
    if (user === null) router.replace(pathname === "/" ? "/login" : `/login?next=${encodeURIComponent(pathname)}`);
  }, [user, router, pathname]);
```

`website/src/app/(auth)/layout.tsx` — add `import { safeNext } from "@/lib/redirect";` and replace the effect body:
```tsx
  useEffect(() => {
    if (user) router.replace(safeNext(new URLSearchParams(window.location.search).get("next")));
  }, [user, router]);
```

- [ ] **Step 4: Run tests, lint, build** — `cd website && npm test && npm run lint && npm run build` → all pass.

- [ ] **Step 5: Commit**
```bash
git add website/src
git commit -m "Website: return to the requested page after logging in"
```

---

### Task 6: Share the solo game's pieces and the podium

**Files:**
- Create: `website/src/components/podium.tsx`
- Modify: `website/src/components/quiz/gameplay.tsx`, `website/src/app/(app)/leaderboard/page.tsx`, `website/src/lib/use-quiz-engine.ts`

**Interfaces:**
- Produces from `components/quiz/gameplay.tsx`: `export function Pill`, `export function OptionTile(props: {index, label, status: OptionStatus, points: number | null, disabled, onClick})`, `export type OptionStatus = "default" | "selected" | "correct" | "wrong"`, `export function labelFor(mode: string, option: QuizOption)`, `export function ClipStage(props: {playing: boolean; revealed: boolean; audioUnavailable: boolean; color: string; correct?: QuizOption})`.
- Produces `components/podium.tsx`: `export type PodiumEntry = {user_id: string; username: string; points: number; tier?: string}`, `export function Podium({entries, myId}: {entries: PodiumEntry[]; myId?: string})`.
- Produces from `use-quiz-engine.ts`: `export class HtmlClipPlayer` with new `tryPlay(): Promise<boolean>`.

This task is a refactor: behaviour must not change. There is no new unit test; the gates are the existing suite, lint, build, and the Step 5 browser check.

- [ ] **Step 1: gameplay.tsx**
- Rename `type Status` to `export type OptionStatus` (update `statusFor`'s return type and `OptionTile`'s prop type).
- Add `export` to `labelFor`, `Pill` and `OptionTile`.
- Change `ClipStage` to plain props and export it:
```tsx
export function ClipStage({ playing, revealed, audioUnavailable, color, correct }: { playing: boolean; revealed: boolean; audioUnavailable: boolean; color: string; correct?: QuizOption }) {
```
  In its body replace `state.isClipPlaying` → `playing` (3 places), `state.audioUnavailable` → `audioUnavailable`, and delete the `const revealed = !!state.lastResult;` line.
- The solo call becomes:
```tsx
      <ClipStage playing={state.isClipPlaying} revealed={!!state.lastResult} audioUnavailable={state.audioUnavailable} color={mode.color} correct={correct} />
```

- [ ] **Step 2: Podium** — move `Podium` and `MEDALS` out of `src/app/(app)/leaderboard/page.tsx` into `src/components/podium.tsx` unchanged except:
```tsx
"use client";

import clsx from "clsx";
import { Crown, UserRound } from "lucide-react";
import { motion } from "motion/react";
import { Card } from "@/components/ui/card";
import { Avatar, TierBadge } from "@/components/ui/misc";
import { formatNumber } from "@/lib/meta";

/** Anyone who can stand on a podium: leaderboard entries, a match's final standings. */
export type PodiumEntry = { user_id: string; username: string; points: number; tier?: string };

const MEDALS = ["#c2a261", "#9ea5ab", "#b08868"];
```
  the signature `export function Podium({ entries, myId }: { entries: PodiumEntry[]; myId?: string })`, and the tier line becomes `{entry.tier ? <TierBadge tier={entry.tier} compact /> : <span className="h-[22px]" />}` inside its existing `<span className="mt-1">`. The leaderboard page imports `Podium` from `@/components/podium` and drops the imports only Podium used (lint reports them).

- [ ] **Step 3: HtmlClipPlayer** — in `src/lib/use-quiz-engine.ts` export the class and add:
```ts
  /** Like play(), but reports whether the browser actually started playback (autoplay can block it). */
  async tryPlay(): Promise<boolean> {
    try {
      await this.audio.play();
      return true;
    } catch {
      return false;
    }
  }
```

- [ ] **Step 4: Run checks** — `cd website && npm test && npm run lint && npm run build` → all pass.

- [ ] **Step 5: Browser check (Playwright MCP)** — with `npm run dev` running on :3000 and logged in: open `/leaderboard` (podium renders with tier badges), then Play → Quick Play → "Let's go": the clip stage, options and reveal flip look as before. No console errors.

- [ ] **Step 6: Commit**
```bash
git add website/src
git commit -m "Website: share gameplay pieces and the podium with multiplayer"
```

---

### Task 7: The live room page

**Files:**
- Create: `website/src/lib/room/use-room.ts`, `website/src/lib/room/use-now.ts`, `website/src/lib/room/use-round-audio.ts`, `website/src/components/multiplayer/player-chips.tsx`, `website/src/components/multiplayer/lobby.tsx`, `website/src/components/multiplayer/round-view.tsx`, `website/src/components/multiplayer/match-results.tsx`, `website/src/app/(game)/room/[code]/layout.tsx`, `website/src/app/(game)/room/[code]/page.tsx`

**Interfaces:**
- Consumes: Tasks 1–6.
- Produces: `useRoom(code) -> {state: RoomState, send(message), dispatch}`, `useNow(active, intervalMs?) -> number`, `useRoundAudio(round, live) -> {unlock(), resume(), playing, blocked, unavailable, startedAt}`; route `/room/[code]`.

Logic is covered by Tasks 2–4; this task wires it to the screen. Gates: lint, build, and Task 10's end-to-end run.

- [ ] **Step 1: Hooks**

`website/src/lib/room/use-now.ts`:
```ts
"use client";

import { useEffect, useState } from "react";

/** Date.now(), refreshed every `intervalMs` while `active`. */
export function useNow(active: boolean, intervalMs = 200): number {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    if (!active) return;
    const timer = setInterval(() => setNow(Date.now()), intervalMs);
    return () => clearInterval(timer);
  }, [active, intervalMs]);
  return now;
}
```

`website/src/lib/room/use-room.ts`:
```ts
"use client";

import { useCallback, useEffect, useReducer, useRef } from "react";
import { renewAccessToken, tokens, wsUrl } from "../api";
import type { ClientMessage, ServerMessage } from "../types";
import { LiveSocket } from "./live-socket";
import { initialRoomState, roomReducer } from "./room-state";

/** Connects to a room for as long as the page is open. */
export function useRoom(code: string) {
  const [state, dispatch] = useReducer(roomReducer, initialRoomState);
  const socketRef = useRef<LiveSocket<ServerMessage> | null>(null);

  useEffect(() => {
    const socket = new LiveSocket<ServerMessage>({
      url: wsUrl(`/ws/rooms/${encodeURIComponent(code)}`),
      token: tokens.access,
      renewToken: renewAccessToken,
      onMessage: (message) => dispatch({ type: "server", message, now: Date.now() }),
      onConnection: (connection) => dispatch({ type: "connection", connection }),
      onFatal: (fatalCode, message) => dispatch({ type: "fatal", code: fatalCode, message }),
    });
    socketRef.current = socket;
    socket.start();
    return () => socket.stop();
  }, [code]);

  const send = useCallback((message: ClientMessage) => socketRef.current?.send(message), []);
  return { state, send, dispatch };
}
```

`website/src/lib/room/use-round-audio.ts`:
```ts
"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { HtmlClipPlayer } from "../use-quiz-engine";
import type { LiveRound } from "./room-state";

// Rejoining this long after the clip started means a reconnect: skip ahead so
// the audio matches everyone else. A shorter delay is a slow load — start from
// the top and measure the guess from then (the server allows up to 1.5 s).
const CATCH_UP_AFTER_MS = 1500;

type Status = { questionId: string | null; startedAt: number | null; playing: boolean; blocked: boolean; unavailable: boolean };
const IDLE: Status = { questionId: null, startedAt: null, playing: false, blocked: false, unavailable: false };

/** Loads each round's clip during the countdown and starts it on schedule. */
export function useRoundAudio(round: LiveRound | null, live: boolean) {
  const playerRef = useRef<HtmlClipPlayer | null>(null);
  const [status, setStatus] = useState<Status>(IDLE);

  useEffect(() => {
    const player = new HtmlClipPlayer();
    playerRef.current = player;
    return () => player.dispose();
  }, []);

  const questionId = round?.question.id ?? null;
  const url = round?.question.clip_preview_url ?? null;
  const offset = round?.question.clip_start_offset_ms ?? 0;
  const clipStartsAt = round?.clipStartsAt ?? 0;

  useEffect(() => {
    const player = playerRef.current;
    if (!player || !live || !questionId || !url) return;
    let cancelled = false;
    let timer: ReturnType<typeof setTimeout> | undefined;
    player.load(url).then(
      () => {
        if (cancelled) return;
        timer = setTimeout(async () => {
          const late = Date.now() - clipStartsAt;
          const skip = late > CATCH_UP_AFTER_MS ? late : 0;
          player.seek(offset + skip);
          const started = await player.tryPlay();
          if (!cancelled) setStatus({ questionId, startedAt: started ? Date.now() - skip : null, playing: started, blocked: !started, unavailable: false });
        }, Math.max(0, clipStartsAt - Date.now()));
      },
      () => {
        if (!cancelled) setStatus({ ...IDLE, questionId, unavailable: true });
      },
    );
    return () => {
      cancelled = true;
      clearTimeout(timer);
      player.stop();
    };
  }, [live, questionId, url, offset, clipStartsAt]);

  const current = status.questionId === questionId && live ? status : IDLE;

  return {
    /** Call from a click so the browser allows the clips to play later. */
    unlock: useCallback(() => playerRef.current?.unlock(), []),
    /** Retry after the browser blocked autoplay. */
    resume: useCallback(async () => {
      const started = (await playerRef.current?.tryPlay()) ?? false;
      if (started) setStatus((s) => ({ ...s, playing: true, blocked: false, startedAt: s.startedAt ?? Date.now() }));
    }, []),
    playing: current.playing,
    blocked: current.blocked,
    unavailable: current.unavailable,
    startedAt: current.startedAt,
  };
}
```

- [ ] **Step 2: Player chips** — `website/src/components/multiplayer/player-chips.tsx`:
```tsx
"use client";

import clsx from "clsx";
import { Check, Crown, WifiOff } from "lucide-react";
import { motion } from "motion/react";
import { Avatar } from "@/components/ui/misc";
import type { RoomPlayer } from "@/lib/types";

/** Everyone in the room: ✓ once they've answered, dimmed while reconnecting, struck through once they've left. */
export function PlayerChips({ players, you, hostId, showAnswered }: { players: RoomPlayer[]; you: string; hostId: string; showAnswered: boolean }) {
  return (
    <ul className="flex flex-wrap gap-2">
      {players.map((p) => (
        <motion.li
          key={p.user_id}
          layout
          initial={{ opacity: 0, scale: 0.9 }}
          animate={{ opacity: p.left ? 0.45 : p.connected ? 1 : 0.6, scale: 1 }}
          className={clsx(
            "flex items-center gap-2 rounded-full border bg-surface py-1 pl-1 pr-3 text-sm",
            p.user_id === you ? "border-primary" : "border-line",
            p.left && "line-through",
          )}
        >
          <span className="relative">
            <Avatar username={p.name} size={26} />
            {showAnswered && p.answered ? (
              <motion.span
                initial={{ scale: 0 }}
                animate={{ scale: 1 }}
                className="absolute -bottom-1 -right-1 grid size-4 place-items-center rounded-full bg-success text-primary-fg"
              >
                <Check className="size-3" />
              </motion.span>
            ) : null}
          </span>
          <span className="max-w-28 truncate text-fg">{p.user_id === you ? "You" : p.name}</span>
          {p.user_id === hostId ? <Crown className="size-3.5 text-[#c2a261]" aria-label="Host" /> : null}
          {!p.connected && !p.left ? <WifiOff className="size-3.5 text-muted" aria-label="Reconnecting" /> : null}
        </motion.li>
      ))}
    </ul>
  );
}
```

- [ ] **Step 3: Lobby** — `website/src/components/multiplayer/lobby.tsx`:
```tsx
"use client";

import { Check, Copy, Share2, Users } from "lucide-react";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { Segmented } from "@/components/ui/misc";
import { useToast } from "@/components/ui/toast";
import { DIFFICULTIES, SOURCES } from "@/lib/meta";
import type { RoomView } from "@/lib/room/room-state";
import type { ClientMessage, Difficulty, RoomSettings } from "@/lib/types";
import { PlayerChips } from "./player-chips";

const COUNTS = ["5", "10", "15", "20"];

export function Lobby({ room, send }: { room: RoomView; send: (message: ClientMessage) => void }) {
  const toast = useToast();
  const [copied, setCopied] = useState(false);
  const isHost = room.hostId === room.you;
  const connected = room.players.filter((p) => p.connected).length;
  const settings = room.settings;
  const editable = isHost && room.kind === "private" && settings.source_type !== "pack";
  const change = (patch: Partial<RoomSettings>) => send({ type: "update_settings", settings: { ...settings, ...patch } });
  const link = () => `${window.location.origin}/room/${room.code}`;

  async function copy() {
    try {
      await navigator.clipboard.writeText(link());
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    } catch {
      toast(`Couldn't copy — the room code is ${room.code}`);
    }
  }

  async function share() {
    if (!navigator.share) return copy();
    await navigator.share({ title: "Join my Songzy room", text: `Room code ${room.code}`, url: link() }).catch(() => {});
  }

  return (
    <div className="flex flex-col gap-6">
      <Card className="text-center">
        <p className="text-xs uppercase tracking-[0.2em] text-muted">Room code</p>
        <p className="mt-2 font-display text-4xl tracking-[0.25em] text-fg sm:text-5xl">{room.code}</p>
        <div className="mt-4 flex justify-center gap-2">
          <Button variant="secondary" size="sm" onClick={copy}>
            {copied ? <Check className="size-4" /> : <Copy className="size-4" />}
            {copied ? "Copied" : "Copy link"}
          </Button>
          <Button variant="secondary" size="sm" onClick={share}>
            <Share2 className="size-4" /> Share
          </Button>
        </div>
      </Card>

      <section>
        <h2 className="mb-3 flex items-center gap-2 text-sm font-semibold text-fg">
          <Users className="size-4 text-muted" /> Players
          <span className="font-normal text-muted">
            {room.players.length}/{room.maxPlayers}
          </span>
        </h2>
        <PlayerChips players={room.players} you={room.you} hostId={room.hostId} showAnswered={false} />
      </section>

      <section>
        <h2 className="mb-3 text-sm font-semibold text-fg">Quiz</h2>
        <Card className="flex flex-col gap-4">
          <p className="text-sm text-muted">
            <span className="font-medium text-fg">{SOURCES[settings.source_type].name}</span> · Classic rules
            {settings.source_type === "pack" ? "" : ` · ${settings.question_count} songs · ${settings.difficulty}`}
          </p>
          {editable ? (
            <div className="flex flex-col gap-3">
              <Segmented
                options={DIFFICULTIES.map((d) => ({ value: d.value, label: d.label }))}
                value={settings.difficulty}
                onChange={(difficulty: Difficulty) => change({ difficulty })}
                layoutId="room-difficulty"
              />
              <Segmented
                options={COUNTS.map((n) => ({ value: n, label: `${n} songs` }))}
                value={String(settings.question_count)}
                onChange={(n) => change({ question_count: Number(n) })}
                layoutId="room-count"
              />
            </div>
          ) : null}
        </Card>
      </section>

      {isHost ? (
        <Button full disabled={connected < 2} onClick={() => send({ type: "start" })}>
          {connected < 2 ? "Waiting for another player…" : `Start game · ${connected} players`}
        </Button>
      ) : (
        <p className="text-center text-sm text-muted">Waiting for the host to start…</p>
      )}
    </div>
  );
}
```

- [ ] **Step 4: Round view** — `website/src/components/multiplayer/round-view.tsx`:
```tsx
"use client";

import clsx from "clsx";
import { Volume2 } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useEffect } from "react";
import { ClipStage, labelFor, OptionTile, Pill, type OptionStatus } from "@/components/quiz/gameplay";
import { Button } from "@/components/ui/button";
import { AnimatedNumber, Avatar } from "@/components/ui/misc";
import { formatNumber, GAME_MODES } from "@/lib/meta";
import type { LiveRound, RoomView } from "@/lib/room/room-state";
import { canAnswer, countdownSeconds, pointsNow, roundPhase, secondsLeft } from "@/lib/room/round-timing";
import { PlayerChips } from "./player-chips";

type Audio = { playing: boolean; blocked: boolean; unavailable: boolean; resume: () => void };

export function RoundView({ room, round, now, audio, onAnswer }: { room: RoomView; round: LiveRound; now: number; audio: Audio; onAnswer: (songId: string) => void }) {
  const phase = roundPhase(round, now);
  const result = round.result;
  const open = canAnswer(round, now);
  const me = room.players.find((p) => p.user_id === room.you);
  const correct = result ? round.question.options.find((o) => o.id === result.correctSongId) : undefined;
  const mine = result?.results.find((r) => r.user_id === room.you);

  // Web extra, as in solo play: 1-4 picks an option.
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.target instanceof HTMLInputElement) return;
      const option = round.question.options[Number(e.key) - 1];
      if (option) onAnswer(option.id);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, round.question, onAnswer]);

  return (
    <div>
      <div className="flex items-center justify-between gap-3">
        <Pill>
          Song {round.index + 1} <span className="text-muted">of {round.count}</span>
        </Pill>
        <Pill>
          <span className="text-muted">Score</span>
          <AnimatedNumber value={me?.score ?? 0} className="font-semibold text-fg" />
        </Pill>
      </div>

      <div className="mt-4">
        <PlayerChips players={room.players} you={room.you} hostId={room.hostId} showAnswered={!result} />
      </div>

      <TimerBar round={round} now={now} difficulty={room.settings.difficulty} revealed={!!result} />

      <div className="relative">
        <ClipStage playing={audio.playing && !result} revealed={!!result} audioUnavailable={audio.unavailable} color={GAME_MODES.classic.color} correct={correct} />
        <AnimatePresence>
          {phase === "countdown" ? (
            <motion.div
              key={countdownSeconds(round, now)}
              initial={{ scale: 1.6, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              exit={{ opacity: 0 }}
              className="absolute inset-0 grid place-items-center font-display text-7xl text-primary"
            >
              {countdownSeconds(round, now)}
            </motion.div>
          ) : null}
        </AnimatePresence>
      </div>

      {audio.blocked && phase === "playing" && !result ? (
        <div className="mt-4 flex justify-center">
          <Button variant="secondary" size="sm" onClick={audio.resume}>
            <Volume2 className="size-4" /> Tap to hear the clip
          </Button>
        </div>
      ) : null}

      <div className="mt-6 space-y-2.5">
        {round.question.options.map((option, i) => (
          <OptionTile
            key={option.id}
            index={i}
            label={labelFor("classic", option)}
            status={statusFor(round, option.id)}
            points={result && mine?.is_correct && option.id === result.correctSongId ? mine.points : null}
            disabled={!open}
            onClick={() => onAnswer(option.id)}
          />
        ))}
      </div>

      <p className="mt-4 text-center text-sm text-muted">{footer(round, phase, mine)}</p>

      {result ? <RoundStandings room={room} round={round} /> : null}
    </div>
  );
}

function statusFor(round: LiveRound, optionId: string): OptionStatus {
  if (!round.result) return optionId === round.myAnswer ? "selected" : "default";
  if (optionId === round.result.correctSongId) return "correct";
  return optionId === round.myAnswer ? "wrong" : "default";
}

function footer(round: LiveRound, phase: string, mine?: { is_correct: boolean; points: number; selected_song_id: string | null }) {
  if (round.result) {
    if (!mine) return "Round over";
    if (mine.is_correct) return `Nice! +${mine.points} points`;
    return mine.selected_song_id ? "Not this time" : "No answer this round";
  }
  if (phase === "countdown") return "Get ready…";
  if (phase === "closed") return "Time's up — revealing…";
  return round.answered ? "Locked in — waiting for the others…" : "Pick the song — faster scores more";
}

function TimerBar({ round, now, difficulty, revealed }: { round: LiveRound; now: number; difficulty: RoomView["settings"]["difficulty"]; revealed: boolean }) {
  const phase = roundPhase(round, now);
  const total = round.closesAt - round.clipStartsAt;
  const fraction = phase === "countdown" ? 1 : Math.max(0, (round.closesAt - now) / total);
  const left = secondsLeft(round, now);
  const urgent = phase === "playing" && left <= 5 && !revealed;
  return (
    <div className="mt-5 flex items-center gap-3">
      <div className="h-1.5 flex-1 overflow-hidden rounded-full bg-surface-2">
        <div
          className="h-full rounded-full transition-[width] duration-200 ease-linear"
          style={{ width: `${revealed ? 0 : fraction * 100}%`, background: urgent ? "var(--danger)" : "var(--primary)" }}
        />
      </div>
      <span className={clsx("w-32 text-right text-xs tabular-nums", urgent ? "text-danger" : "text-muted")}>
        {revealed ? "Round over" : phase === "countdown" ? "Get ready" : phase === "playing" ? `${left}s · ${pointsNow(round, difficulty, now)} pts` : "Time's up"}
      </span>
    </div>
  );
}

function RoundStandings({ room, round }: { room: RoomView; round: LiveRound }) {
  const byUser = new Map(round.result!.results.map((r) => [r.user_id, r]));
  return (
    <ol className="mt-6 flex flex-col gap-2">
      {room.standings.map((s, i) => {
        const r = byUser.get(s.user_id);
        return (
          <motion.li key={s.user_id} layout className="flex items-center gap-3 rounded-2xl border border-line bg-surface px-4 py-2.5 text-sm shadow-soft">
            <span className="w-5 font-semibold tabular-nums text-muted">{i + 1}</span>
            <Avatar username={s.name} size={28} />
            <span className="min-w-0 flex-1 truncate text-fg">{s.user_id === room.you ? "You" : s.name}</span>
            {r ? (
              <span className={clsx("text-xs font-semibold", r.is_correct ? "text-success" : "text-muted")}>
                {r.is_correct ? `+${r.points}` : r.selected_song_id ? "Wrong" : "No answer"}
              </span>
            ) : null}
            <span className="w-14 text-right font-display font-semibold tabular-nums text-fg">{formatNumber(s.score)}</span>
          </motion.li>
        );
      })}
    </ol>
  );
}
```

- [ ] **Step 5: Match results** — `website/src/components/multiplayer/match-results.tsx`:
```tsx
"use client";

import clsx from "clsx";
import { motion } from "motion/react";
import { useRouter } from "next/navigation";
import { Podium } from "@/components/podium";
import { Button } from "@/components/ui/button";
import { Avatar } from "@/components/ui/misc";
import { formatNumber, ordinal } from "@/lib/meta";
import type { RoomView } from "@/lib/room/room-state";
import type { ClientMessage, FinalStanding, GameOverMessage } from "@/lib/types";

export function MatchResults({ room, send, onLeave }: { room: RoomView; send: (message: ClientMessage) => void; onLeave: () => void }) {
  const router = useRouter();
  const over = room.gameOver!;
  const mine = over.standings.find((s) => s.user_id === room.you);
  const { title, subtitle } = headline(over, mine);
  const isHost = room.hostId === room.you;
  const stillHere = room.players.filter((p) => p.connected && !p.left).length;

  return (
    <div className="flex flex-col items-center text-center">
      <motion.h1 initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} className="font-display text-3xl text-fg">
        {title}
      </motion.h1>
      <p className="mt-1 text-sm text-muted">{subtitle}</p>

      <div className="mt-8 w-full">
        <Podium entries={over.standings.slice(0, 3).map((s) => ({ user_id: s.user_id, username: s.name, points: s.score }))} myId={room.you} />
      </div>

      <ol className="mt-6 flex w-full flex-col gap-2 text-left">
        {over.standings.map((s) => (
          <li key={s.user_id} className={clsx("flex items-center gap-3 rounded-2xl border bg-surface px-4 py-3 text-sm shadow-soft", s.user_id === room.you ? "border-primary" : "border-line")}>
            <span className="w-9 font-semibold text-muted">{ordinal(s.placement)}</span>
            <Avatar username={s.name} size={32} />
            <span className="min-w-0 flex-1">
              <span className="block truncate font-medium text-fg">{s.user_id === room.you ? "You" : s.name}</span>
              <span className="block truncate text-xs text-muted">
                {s.correct} correct · best streak {s.best_streak}
              </span>
            </span>
            <ResultBadge result={s.result} />
            <span className="w-14 text-right font-display text-lg font-semibold tabular-nums text-accent">{formatNumber(s.score)}</span>
          </li>
        ))}
      </ol>

      <div className="mt-8 flex w-full flex-col gap-3 sm:flex-row">
        {room.kind === "quick" ? (
          <Button full onClick={() => router.push("/quick-match")}>
            Find another opponent
          </Button>
        ) : isHost ? (
          <Button full disabled={stillHere < 2} onClick={() => send({ type: "play_again" })}>
            {stillHere < 2 ? "Everyone else left" : "Play again"}
          </Button>
        ) : (
          <p className="w-full self-center text-sm text-muted">Waiting for the host to play again…</p>
        )}
        <Button full variant="secondary" onClick={onLeave}>
          Leave
        </Button>
      </div>
    </div>
  );
}

function headline(over: GameOverMessage, mine?: FinalStanding) {
  if (!mine) return { title: "Game over", subtitle: "" };
  if (mine.result === "win") {
    return { title: "You win!", subtitle: over.reason === "completed" ? `${formatNumber(mine.score)} points` : "Everyone else left the game" };
  }
  if (mine.result === "draw") return { title: "It's a draw!", subtitle: `Tied at the top with ${formatNumber(mine.score)} points` };
  return { title: `You placed ${ordinal(mine.placement)}`, subtitle: `${formatNumber(mine.score)} points` };
}

function ResultBadge({ result }: { result: FinalStanding["result"] }) {
  const tone = { win: "text-success", draw: "text-[#c2a261]", loss: "text-muted" }[result];
  return <span className={clsx("text-xs font-semibold uppercase tracking-wide", tone)}>{result}</span>;
}
```

- [ ] **Step 6: The page**

`website/src/app/(game)/room/[code]/layout.tsx`:
```tsx
import type { Metadata } from "next";

export const metadata: Metadata = { title: "Live room" };

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
```

`website/src/app/(game)/room/[code]/page.tsx`:
```tsx
"use client";

import { useQueryClient } from "@tanstack/react-query";
import { Users, WifiOff, X } from "lucide-react";
import { useParams, useRouter } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { Lobby } from "@/components/multiplayer/lobby";
import { MatchResults } from "@/components/multiplayer/match-results";
import { RoundView } from "@/components/multiplayer/round-view";
import { Button } from "@/components/ui/button";
import { Dialog, Equalizer } from "@/components/ui/dialog";
import { ErrorState } from "@/components/ui/misc";
import { useToast } from "@/components/ui/toast";
import { QUIZ_RESULT_KEYS } from "@/lib/queries";
import { canAnswer, responseTimeMs } from "@/lib/room/round-timing";
import { useNow } from "@/lib/room/use-now";
import { useRoom } from "@/lib/room/use-room";
import { useRoundAudio } from "@/lib/room/use-round-audio";

const TITLES: Record<string, string> = { lobby: "Lobby", starting: "Starting", finished: "Results" };

export default function RoomPage() {
  const { code } = useParams<{ code: string }>();
  const router = useRouter();
  const toast = useToast();
  const queryClient = useQueryClient();
  const { state, send, dispatch } = useRoom(code.toUpperCase());
  const room = state.room;
  const stage = room?.stage;
  const round = room?.round ?? null;
  const live = stage === "countdown" || stage === "playing";
  const audio = useRoundAudio(round, live);
  const now = useNow(live || stage === "reveal");
  const [soundAsked, setSoundAsked] = useState(false);
  const [confirmLeave, setConfirmLeave] = useState(false);

  useEffect(() => {
    if (state.notice) toast(state.notice.message);
  }, [state.notice, toast]);

  // A finished match changes stats, history and the leaderboards.
  useEffect(() => {
    if (stage === "finished") QUIZ_RESULT_KEYS.forEach((queryKey) => queryClient.invalidateQueries({ queryKey }));
  }, [stage, queryClient]);

  const answer = useCallback(
    (songId: string) => {
      const at = Date.now();
      if (!round || !canAnswer(round, at)) return;
      send({ type: "answer", question_id: round.question.id, selected_song_id: songId, response_time_ms: responseTimeMs(round, audio.startedAt, at) });
      dispatch({ type: "answered", songId });
    },
    [round, send, dispatch, audio.startedAt],
  );

  const leave = () => {
    send({ type: "leave" });
    router.push("/play");
  };
  const inGame = !!stage && stage !== "lobby" && stage !== "finished";

  if (state.fatal) {
    return (
      <Centered>
        <ErrorState message={state.fatal.message} />
        <Button variant="secondary" className="mt-4" onClick={() => router.push("/multiplayer")}>
          Back to multiplayer
        </Button>
      </Centered>
    );
  }

  if (!room) {
    return (
      <Centered>
        <Equalizer playing />
        <p className="mt-4 text-sm text-muted">Joining room {code.toUpperCase()}…</p>
      </Centered>
    );
  }

  return (
    <div className="mx-auto min-h-dvh max-w-2xl px-4 pb-16 pt-5">
      <header className="mb-6 flex items-center gap-3">
        <Button variant="ghost" size="icon" aria-label="Leave room" onClick={() => (inGame ? setConfirmLeave(true) : leave())}>
          <X className="size-5" />
        </Button>
        <span className="flex items-center gap-1.5 text-sm font-medium text-muted">
          <Users className="size-4" /> {room.kind === "quick" ? "1v1 Battle" : `Room ${room.code}`}
          {TITLES[room.stage] ? ` · ${TITLES[room.stage]}` : null}
        </span>
        {state.connection === "reconnecting" ? (
          <span className="ml-auto inline-flex items-center gap-1.5 rounded-full border border-line bg-surface px-3 py-1 text-xs text-muted">
            <WifiOff className="size-3.5" /> Reconnecting…
          </span>
        ) : null}
      </header>

      {room.stage === "lobby" ? (
        <Lobby room={room} send={send} />
      ) : room.stage === "starting" ? (
        <Centered>
          <Equalizer playing />
          <p className="mt-4 text-sm text-muted">Picking the songs…</p>
        </Centered>
      ) : room.stage === "finished" && room.gameOver ? (
        <MatchResults room={room} send={send} onLeave={leave} />
      ) : round ? (
        <RoundView room={room} round={round} now={now} audio={audio} onAnswer={answer} />
      ) : (
        <Centered>
          <Equalizer playing />
          <p className="mt-4 text-sm text-muted">Next song coming up…</p>
        </Centered>
      )}

      <Dialog
        open={!soundAsked}
        title="Play with sound?"
        message="Everyone hears the same clip at the same moment — turn sound on so you don't miss the start."
        confirmLabel="Turn sound on"
        cancelLabel="Not now"
        onConfirm={() => {
          audio.unlock();
          setSoundAsked(true);
        }}
        onCancel={() => setSoundAsked(true)}
      />
      <Dialog
        open={confirmLeave}
        title="Leave the game?"
        message="You'll keep the points you have, but it counts as a loss."
        confirmLabel="Leave"
        accent="var(--danger)"
        onConfirm={leave}
        onCancel={() => setConfirmLeave(false)}
      />
    </div>
  );
}

function Centered({ children }: { children: React.ReactNode }) {
  return <div className="flex min-h-[60dvh] flex-col items-center justify-center px-4 text-center">{children}</div>;
}
```

- [ ] **Step 7: Checks** — `cd website && npm test && npm run lint && npm run build` → all pass. If lint flags `Date.now()` in `useNow`'s initializer (react-hooks purity), keep the lazy initializer form shown — it runs once, outside render.

- [ ] **Step 8: Commit**
```bash
git add website/src
git commit -m "Website: live room page — lobby, rounds, reveal and results"
```

---

### Task 8: Ways in — Play tab, /multiplayer, create room, quick match

**Files:**
- Create: `website/src/app/(app)/multiplayer/page.tsx`, `website/src/app/(app)/multiplayer/layout.tsx`, `website/src/app/(game)/quick-match/page.tsx`, `website/src/app/(game)/quick-match/layout.tsx`
- Modify: `website/src/app/(app)/play/page.tsx`, `website/src/app/(app)/quiz/new/page.tsx`, `website/src/components/app-shell.tsx`

**Interfaces:**
- Consumes: `LIVE_MODES`, `roomApi` (Task 1), `LiveSocket` (Task 3), `useNow` (Task 7).
- Produces routes: `/multiplayer`, `/quick-match`, `/quiz/new?room=2|8`.

- [ ] **Step 1: /multiplayer**

`website/src/app/(app)/multiplayer/layout.tsx`:
```tsx
import type { Metadata } from "next";

export const metadata: Metadata = { title: "Multiplayer" };

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
```

`website/src/app/(app)/multiplayer/page.tsx`:
```tsx
"use client";

import { Plus, Shuffle, UserPlus } from "lucide-react";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card, IconTile } from "@/components/ui/card";
import { PageHeader } from "@/components/ui/misc";
import { useToast } from "@/components/ui/toast";
import { Watermark } from "@/components/ui/watermark";
import { errorText } from "@/lib/api";
import { roomApi } from "@/lib/endpoints";
import { LIVE_MODES } from "@/lib/meta";

export default function MultiplayerPage() {
  const router = useRouter();
  const toast = useToast();
  const [code, setCode] = useState("");
  const [checking, setChecking] = useState(false);

  async function join(e: React.FormEvent) {
    e.preventDefault();
    const clean = code.trim().toUpperCase();
    if (!/^[A-Z0-9]{6}$/.test(clean)) return toast("Room codes are 6 letters and numbers.");
    setChecking(true);
    try {
      const preview = await roomApi.preview(clean);
      if (preview.exists && preview.joinable) return router.push(`/room/${clean}`);
      toast(preview.exists ? "That room is full or its game has already started." : "No room with that code — check it and try again.");
    } catch (err) {
      toast(errorText(err));
    }
    setChecking(false);
  }

  return (
    <>
      <PageHeader title="Play live" subtitle="Same songs at the same moment — the fastest right answer scores most." />
      <div className="grid gap-4 lg:grid-cols-2">
        <LiveCard mode={LIVE_MODES.battle}>
          <Button full onClick={() => router.push("/quick-match")}>
            <Shuffle className="size-4" /> Find an opponent
          </Button>
          <Button full variant="secondary" onClick={() => router.push("/quiz/new?room=2")}>
            <UserPlus className="size-4" /> Challenge a friend
          </Button>
        </LiveCard>
        <LiveCard mode={LIVE_MODES.room}>
          <Button full onClick={() => router.push("/quiz/new?room=8")}>
            <Plus className="size-4" /> Create a room
          </Button>
          <form onSubmit={join} className="flex gap-2">
            <input
              value={code}
              onChange={(e) => setCode(e.target.value.toUpperCase())}
              maxLength={6}
              placeholder="Room code"
              aria-label="Room code"
              autoCapitalize="characters"
              className="h-11 min-w-0 flex-1 rounded-xl border border-line bg-surface px-3.5 text-sm uppercase tracking-[0.3em] text-fg outline-none placeholder:tracking-normal focus:border-primary"
            />
            <Button type="submit" variant="secondary" loading={checking}>
              Join
            </Button>
          </form>
        </LiveCard>
      </div>
    </>
  );
}

function LiveCard({ mode, children }: { mode: (typeof LIVE_MODES)[keyof typeof LIVE_MODES]; children: React.ReactNode }) {
  const Icon = mode.icon;
  return (
    <Card className="relative isolate flex flex-col gap-5 overflow-hidden">
      <Watermark icon={Icon} color={mode.color} className="-right-4 -top-6 size-28" />
      <div className="flex items-center gap-3">
        <IconTile color={mode.color}>
          <Icon className="size-5" />
        </IconTile>
        <span>
          <span className="block font-medium text-fg">{mode.name}</span>
          <span className="block text-sm text-muted">{mode.tagline}</span>
        </span>
      </div>
      <div className="flex flex-col gap-2">{children}</div>
    </Card>
  );
}
```

- [ ] **Step 2: Play tab** — in `website/src/app/(app)/play/page.tsx` import `LIVE_MODES` and add before the "Coming soon" label:
```tsx
      <SectionLabel>Play live</SectionLabel>
      <Stagger className="grid gap-3 sm:grid-cols-2">
        {Object.values(LIVE_MODES).map((mode) => {
          const Icon = mode.icon;
          return (
            <HoverCard key={mode.name} accent={mode.color} watermark={Icon} onClick={() => router.push("/multiplayer")} className="flex items-center gap-4">
              <IconTile color={mode.color}>
                <Icon className="size-5" />
              </IconTile>
              <span className="min-w-0 flex-1">
                <span className="block font-medium text-fg">{mode.name}</span>
                <span className="block text-sm text-muted">{mode.tagline}</span>
              </span>
              <span className="rounded-full bg-[color-mix(in_srgb,var(--danger)_14%,transparent)] px-2.5 py-1 text-xs font-semibold text-danger">Live</span>
            </HoverCard>
          );
        })}
      </Stagger>
```
In `website/src/components/app-shell.tsx`, keep Play highlighted on the live pages:
```ts
const isActive = (pathname: string, href: string) =>
  href === "/"
    ? pathname === "/" || pathname.startsWith("/daily")
    : href === "/play"
      ? pathname.startsWith("/play") || pathname.startsWith("/multiplayer") || pathname.startsWith("/quiz")
      : pathname.startsWith(href);
```

- [ ] **Step 3: Create room from the quiz config** — in `website/src/app/(app)/quiz/new/page.tsx`:
- Imports: add `useRouter` to the `next/navigation` import, `roomApi` to the endpoints import, `usePacks` to the queries import, `QuizPack` to the types import.
- Replace `type Source` and the count constants:
```ts
type Source = Extract<QuizSourceType, "random" | "artist" | "genre" | "playlist" | "pack">;
const COUNT_MIN = 5;
const COUNT_STEP = 5;
```
- In `QuizConfig`, before `mode`:
```ts
  // ?room=2 (challenge a friend) or ?room=8 (multiplayer room): the same steps create a live room.
  const roomSize = params.get("room");
  const forRoom = roomSize === "2" || roomSize === "8";
  const router = useRouter();
  const toast = useToast();
  const [creating, setCreating] = useState(false);
  const [pack, setPack] = useState<QuizPack | null>(null);
  const countMax = forRoom ? 20 : 30;
```
  change `mode` to `const mode: GameMode = forRoom ? "classic" : (params.get("mode") as GameMode) in GAME_MODES ? (params.get("mode") as GameMode) : "classic";`
  and `sources` to `[..existing.., ...(forRoom ? (["pack"] as Source[]) : [])]`.
- Header: `const header = forRoom ? { title: roomSize === "2" ? "Challenge a friend" : "Create a room", subtitle: "Pick the songs — everyone plays the same quiz live." } : <existing expression>;`
- `ready` gains `pack: !!pack`.
- Add:
```ts
  async function createRoom() {
    setCreating(true);
    try {
      const { code } = await roomApi.create(
        {
          source_type: source,
          difficulty,
          question_count: count,
          provider_artist_ids: source === "artist" && artist ? [artist.provider_artist_id] : [],
          genre_names: source === "genre" && genre ? [genre.name] : [],
          playlist_ids: source === "playlist" && playlist ? [playlist.id] : [],
          pack_id: source === "pack" && pack ? pack.id : null,
        },
        Number(roomSize),
      );
      router.push(`/room/${code}`);
    } catch (err) {
      toast(errorText(err));
      setCreating(false);
    }
  }
```
- In the source switch add `source === "pack" ? <PackPicker selected={pack} onSelect={setPack} /> :` before the playlist fallback, and label the pack pill "Pack" (`s === "random" ? "Random" : s === "pack" ? "Pack" : meta.name.split(" ")[0]`).
- Hide the Difficulty and Questions steps when `source === "pack"` (the pack sets both); use `countMax` instead of `COUNT_MAX`.
- The final button: `<Button ... disabled={!ready} loading={busy || creating} onClick={forRoom ? createRoom : start}>{forRoom ? "Create room" : "Start quiz"}</Button>`.
- Add the picker:
```tsx
function PackPicker({ selected, onSelect }: { selected: QuizPack | null; onSelect: (p: QuizPack) => void }) {
  const packs = usePacks();
  if (packs.isPending) return <Skeleton className="h-28" />;
  if (packs.isError) return <ErrorState message="Couldn't load quiz packs right now." onRetry={() => packs.refetch()} />;
  return (
    <div className="flex flex-wrap gap-2">
      {packs.data.map((p) => (
        <button
          key={p.id}
          onClick={() => onSelect(p)}
          className={clsx(
            "rounded-full border px-4 py-2 text-sm transition-colors",
            selected?.id === p.id ? "border-primary bg-primary text-primary-fg" : "border-line bg-surface text-muted hover:text-fg",
          )}
        >
          {p.title} · {p.question_count} songs
        </button>
      ))}
    </div>
  );
}
```

- [ ] **Step 4: Quick match**

`website/src/app/(game)/quick-match/layout.tsx`: same as the room layout with `title: "Finding an opponent"`.

`website/src/app/(game)/quick-match/page.tsx`:
```tsx
"use client";

import { Swords } from "lucide-react";
import { motion } from "motion/react";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { Button } from "@/components/ui/button";
import { Equalizer } from "@/components/ui/dialog";
import { Avatar, ErrorState } from "@/components/ui/misc";
import { renewAccessToken, tokens, wsUrl } from "@/lib/api";
import { LiveSocket } from "@/lib/room/live-socket";
import { useNow } from "@/lib/room/use-now";
import type { QuickMatchMessage } from "@/lib/types";

const LONELY_AFTER_S = 60;

type Search = { status: "searching" } | { status: "matched"; opponent: string } | { status: "error"; message: string };

export default function QuickMatchPage() {
  const router = useRouter();
  const [search, setSearch] = useState<Search>({ status: "searching" });
  const [startedAt] = useState(() => Date.now());
  const now = useNow(search.status === "searching", 1000);

  useEffect(() => {
    let timer: ReturnType<typeof setTimeout> | undefined;
    const socket = new LiveSocket<QuickMatchMessage>({
      url: wsUrl("/ws/quick-match"),
      token: tokens.access,
      renewToken: renewAccessToken,
      onConnection: () => {},
      onFatal: (_code, message) => setSearch({ status: "error", message }),
      onMessage: (msg) => {
        if (msg.type === "error") setSearch({ status: "error", message: msg.message });
        if (msg.type !== "matched") return;
        setSearch({ status: "matched", opponent: msg.opponent.name });
        timer = setTimeout(() => router.replace(`/room/${msg.room_code}`), 1200);
      },
    });
    socket.start();
    return () => {
      clearTimeout(timer);
      socket.stop(); // leaves the queue
    };
  }, [router]);

  const waited = Math.max(0, Math.floor((now - startedAt) / 1000));

  return (
    <div className="mx-auto flex min-h-dvh max-w-md flex-col items-center justify-center px-4 text-center">
      {search.status === "matched" ? (
        <motion.div initial={{ scale: 0.8, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} className="flex flex-col items-center">
          <Swords className="size-10 text-primary" />
          <h1 className="mt-4 font-display text-3xl text-fg">Opponent found</h1>
          <span className="mt-5 flex items-center gap-3 text-lg text-fg">
            <Avatar username={search.opponent} size={44} /> {search.opponent}
          </span>
        </motion.div>
      ) : search.status === "error" ? (
        <>
          <ErrorState message={search.message} />
          <Button variant="secondary" className="mt-4" onClick={() => router.push("/multiplayer")}>
            Back
          </Button>
        </>
      ) : (
        <>
          <div className="scale-[2.2]">
            <Equalizer playing />
          </div>
          <h1 className="mt-10 font-display text-3xl text-fg">Finding an opponent…</h1>
          <p className="mt-2 text-sm tabular-nums text-muted">{waited}s</p>
          {waited >= LONELY_AFTER_S ? (
            <div className="mt-6 flex flex-col items-center gap-3">
              <p className="text-sm text-muted">No one&apos;s around right now. Keep waiting, or play a friend instead.</p>
              <Button onClick={() => router.push("/quiz/new?room=2")}>Challenge a friend</Button>
            </div>
          ) : null}
          <Button variant="ghost" className="mt-8" onClick={() => router.push("/multiplayer")}>
            Cancel
          </Button>
        </>
      )}
    </div>
  );
}
```

- [ ] **Step 5: Checks** — `cd website && npm test && npm run lint && npm run build` → all pass.

- [ ] **Step 6: Commit**
```bash
git add website/src
git commit -m "Website: multiplayer entry page, create/join room, quick match"
```

---

### Task 9: Profile, history and leaderboard

**Files:**
- Modify: `website/src/app/(app)/profile/page.tsx`, `website/src/app/(app)/leaderboard/page.tsx`

- [ ] **Step 1: Leaderboard chip** — in `MODE_CHIPS` after the "All modes" entry (import `Users` and `LIVE_MODES`):
```ts
  { value: "multiplayer" as LeaderboardMode, label: "Multiplayer", icon: Users, color: LIVE_MODES.room.color },
```

- [ ] **Step 2: Profile multiplayer block** — in `website/src/app/(app)/profile/page.tsx` (imports: `Swords` from lucide, `Link` from `next/link`, `LIVE_MODES, ordinal` from meta, `MultiplayerStats` type), after the "Points by mode" block in the left column:
```tsx
          {stats.data ? (
            <>
              <SectionLabel>Multiplayer</SectionLabel>
              <MultiplayerCard stats={stats.data.multiplayer} />
            </>
          ) : null}
```
and add:
```tsx
function MultiplayerCard({ stats }: { stats: MultiplayerStats }) {
  if (stats.games === 0) {
    return (
      <Card className="flex items-center gap-3 text-sm text-muted">
        <Swords className="size-5 shrink-0" />
        <span>
          No live games yet —{" "}
          <Link href="/multiplayer" className="font-medium text-primary hover:underline">
            play a 1v1 or a room
          </Link>
          .
        </span>
      </Card>
    );
  }
  const tiles = [
    { label: "Games", value: formatNumber(stats.games) },
    { label: "Wins", value: formatNumber(stats.wins) },
    { label: "Losses", value: formatNumber(stats.losses) },
    { label: "Draws", value: formatNumber(stats.draws) },
    { label: "Win rate", value: formatPercent(stats.win_rate) },
  ];
  return (
    <div className="grid grid-cols-2 gap-3 sm:grid-cols-5">
      {tiles.map((t) => (
        <div key={t.label} className={clsx(ROW, "text-center")}>
          <p className="font-display text-2xl font-semibold tabular-nums text-fg">{t.value}</p>
          <p className="text-xs text-muted">{t.label}</p>
        </div>
      ))}
    </div>
  );
}
```

- [ ] **Step 3: History tag** — in `HistoryRow` replace the first four lines of the body with:
```tsx
  const source = SOURCES[item.source_type];
  const live = item.match ? (item.match.player_count === 2 ? LIVE_MODES.battle : LIVE_MODES.room) : null;
  // Live games are named by their live mode; non-classic by game mode; classic by song source (as the app).
  const mode = live ?? (item.game_mode === "classic" ? source : GAME_MODES[item.game_mode]);
  const Icon = mode?.icon ?? source.icon;
```
the title span content becomes `{live ? live.name : (item.quiz_name ?? mode?.name ?? source.name)}`, and the subtitle becomes:
```tsx
          {item.match?.placement ? `${ordinal(item.match.placement)} of ${item.match.player_count} · ` : ""}
          {difficulty} · {item.correct_answers}/{answered} correct · {timeAgo(item.completed_at)}
```

- [ ] **Step 4: Checks** — `cd website && npm test && npm run lint && npm run build` → all pass.

- [ ] **Step 5: Commit**
```bash
git add website/src
git commit -m "Website: multiplayer record on the profile, history and leaderboard"
```

---

### Task 10: End-to-end run and docs

**Files:**
- Scratch (not committed): `<scratchpad>/mp_opponent.py`
- Modify: `docs/WEBSITE_STATUS.md`, `docs/API_REFERENCE.md` (Web column only if wrong)

- [ ] **Step 1: A scripted second player** — runs in the backend container (it has `websockets` and `httpx`). Usage: `python - host` (creates a room and prints its code, then answers each round), `python - join CODE`, `python - quick`. It answers each round 1.5 s after the clip starts by picking the first option (a client can't know the right answer, so it's right about 1 time in 4), and prints every message type it receives.
```python
import asyncio, json, sys
import httpx, websockets
from sqlalchemy import select
from app.core.security import create_access_token
from app.db.session import AsyncSessionLocal
from app.models.user import User

API, WS = "http://localhost:8000/api/v1", "ws://localhost:8000/api/v1"

async def token():
    async with AsyncSessionLocal() as db:
        u = await db.scalar(select(User).where(User.username == "mp_bot"))
        if u is None:
            u = User(username="mp_bot", email="mp_bot@example.com", hashed_password="x"); db.add(u); await db.commit()
        return create_access_token(str(u.id))

async def play(code, tok, start_when=None):
    async with websockets.connect(f"{WS}/ws/rooms/{code}") as ws:
        await ws.send(json.dumps({"type": "auth", "token": tok}))
        async for raw in ws:
            m = json.loads(raw); print("<-", m["type"], m.get("code", ""), flush=True)
            if m["type"] == "player_joined" and start_when and m["player"]["name"] != "mp_bot":
                await asyncio.sleep(1); await ws.send(json.dumps({"type": "start"}))
            if m["type"] == "round_start":
                await asyncio.sleep(m["starts_in_ms"] / 1000 + 1.5)
                await ws.send(json.dumps({"type": "answer", "question_id": m["question"]["id"],
                                          "selected_song_id": m["question"]["options"][0]["id"], "response_time_ms": 1500}))
            if m["type"] == "game_over":
                print("standings:", [(s["name"], s["score"], s["result"]) for s in m["standings"]], flush=True)
                if m.get("reason") and start_when is None: return

async def main():
    tok, cmd = await token(), sys.argv[1]
    if cmd == "host":
        async with httpx.AsyncClient() as http:
            r = await http.post(f"{API}/rooms", headers={"Authorization": f"Bearer {tok}"},
                                json={"settings": {"source_type": "random", "difficulty": "easy", "question_count": 5}})
        code = r.json()["code"]; print("ROOM", code, flush=True)
        await play(code, tok, start_when="joined")
    elif cmd == "join":
        await play(sys.argv[2].upper(), tok)
    elif cmd == "quick":
        async with websockets.connect(f"{WS}/ws/quick-match") as ws:
            await ws.send(json.dumps({"type": "auth", "token": tok}))
            async for raw in ws:
                m = json.loads(raw); print("<-", m)
                if m["type"] == "matched": break
        await play(m["room_code"], tok)

asyncio.run(main())
```
Run with: `cd backend && docker compose exec -T backend python - <cmd> [CODE] < <scratchpad>/mp_opponent.py` (in the background for long runs).

- [ ] **Step 2: Scenarios in a real browser (Playwright MCP, `npm run dev` on :3000, logged in as a normal user)** — record pass/fail for each in the ledger:
1. **Host a room:** Play → "Multiplayer Room" → Create a room → Random, Easy, 5 → Create room. Lobby shows the code; run the bot with `join <CODE>`; the bot's chip appears; Start. 5 rounds: 3‑2‑1 countdown, clip plays, timer counts down with points, answering locks in ("waiting for the others"), ✓ chips, reveal shows the right song and round points; results page shows podium, placements and Play again. Then Play again starts a new game.
2. **Join by code:** bot `host` prints a code; /multiplayer → type the code in lower case → Join; bot starts; play to the end.
3. **Quick match:** /multiplayer → Find an opponent; searching screen; bot `quick`; "Opponent found: mp_bot"; game starts on its own; results show "Find another opponent".
4. **Reconnect:** mid-round, reload the room page → "Joining room…", then the same round continues with the remaining time and my earlier answer marked.
5. **Errors:** open `/room/ZZZZZZ` → "No room with that code" with a way back; open a finished quick room link → error screen, no reconnect loop (network tab: one socket).
6. **Logged out link:** log out, open `/room/<CODE>` → login → back in the room.
7. **Profile and ranks:** Profile shows the Multiplayer block and "1st of 2" history rows; Leaderboard → Multiplayer chip shows the board.
8. **Layout:** each screen at 375 px and 1440 px, light and dark — no horizontal scroll, nothing cut off.

- [ ] **Step 3: Docs** — `docs/WEBSITE_STATUS.md`: W7 → ✅, tick the W7 "Next up" item, change-log row (what shipped + the three rulings at the top of this plan). Check `docs/API_REFERENCE.md` Multiplayer rows already say `W7`.

- [ ] **Step 4: Final checks and commit**

Run: `cd website && npm test && npm run lint && npm run build` → all pass.
```bash
git add docs/WEBSITE_STATUS.md
git commit -m "Website multiplayer (W7) done; update tracker"
```
