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
