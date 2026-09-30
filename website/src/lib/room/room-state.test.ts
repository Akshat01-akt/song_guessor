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
      round: { index: 2, count: 5, question, starts_in_ms: 0, ms_left: 9000, answer_window_ms: 15000, answered: true, your_answer: "s3" },
    }), 50_000);
    // 6 s into a 15 s window: the clip started before the snapshot arrived
    expect(state.room?.round).toMatchObject({ index: 2, clipStartsAt: 44_000, closesAt: 59_000, myAnswer: "s3", answered: true, result: null });
  });

  it("room_state during the countdown keeps the scheduled start", () => {
    const state = server(initialRoomState, snapshot({
      stage: "countdown",
      round: { index: 0, count: 5, question, starts_in_ms: 2000, ms_left: 17000, answer_window_ms: 15000, answered: false, your_answer: null },
    }), 50_000);
    expect(state.room?.round).toMatchObject({ clipStartsAt: 52_000, closesAt: 67_000 });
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
