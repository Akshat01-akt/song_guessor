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
    // Rejoining mid-round: the clip started before this snapshot, so work back from when answers close.
    const closesAt = msg.round ? now + msg.round.ms_left : 0;
    const round: LiveRound | null = msg.round && {
      index: msg.round.index,
      count: msg.round.count,
      question: msg.round.question,
      clipStartsAt: msg.round.starts_in_ms > 0 ? now + msg.round.starts_in_ms : closesAt - msg.round.answer_window_ms,
      closesAt,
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
