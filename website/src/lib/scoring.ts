import type { Difficulty, GameMode } from "./types";

// Port of the app's lib/features/quiz/domain/checkpoint_scoring.dart, which
// mirrors backend quiz_service.py. Only drives the live "points if correct"
// readout — the server's AnswerResult is always the real score.

const CHECKPOINTS_MS = [3000, 5000, 7000, 9000, 12000, 15000];
const TIER_MULTIPLIERS = [1.0, 0.85, 0.7, 0.55, 0.4, 0.25];
const BASE_POINTS: Record<string, number> = { easy: 100, medium: 150, hard: 250 };
const CLIP_OFFSET_MS: Record<string, number> = { easy: 0, medium: 5000, hard: 12000 };
const CLIP_LEVELS_MS = [3000, 5000, 7000, 9000, 12000];

const MODE_TIERS: Partial<Record<GameMode, [number[], number[]]>> = {
  speed: [
    [2000, 4000, 6000, 8000, 10000],
    [1.5, 1.25, 1.0, 0.75, 0.5],
  ],
  progressive: [
    [500, 1000, 2000, 4000, 8000],
    [3.0, 2.5, 2.0, 1.5, 1.0],
  ],
};

const STREAK_MILESTONE_BONUS: Record<number, number> = { 3: 50, 5: 100, 10: 250, 20: 500 };

/** Mirrors backend MAX_WRONG_ANSWERS['lives']. */
export const MAX_LIVES = 3;

export const isEndless = (mode: GameMode) => mode === "streak" || mode === "lives";

/** Clip levels the player moves through, shortest first. */
export function levelsFor(mode: GameMode): number[] {
  if (mode === "speed") return [10000];
  if (mode === "progressive") return MODE_TIERS.progressive![0];
  return CLIP_LEVELS_MS;
}

/** How long the player has to guess before an automatic miss. */
export const guessLimitMs = (mode: GameMode) => (mode === "speed" ? 10000 : 60000);

function tierForElapsed(elapsedMs: number, mode: GameMode): number | null {
  const checkpoints = MODE_TIERS[mode]?.[0] ?? CHECKPOINTS_MS;
  const index = checkpoints.findIndex((c) => elapsedMs <= c);
  return index === -1 ? null : index + 1;
}

function streakMultiplier(streak: number): number {
  if (streak >= 10) return 2.0;
  if (streak >= 5) return 1.5;
  if (streak >= 3) return 1.2;
  if (streak >= 2) return 1.1;
  return 1.0;
}

/** A mixed quiz picks difficulty per question; the clip offset reveals which. */
function effectiveDifficulty(difficulty: Difficulty, clipStartOffsetMs: number): string {
  if (difficulty !== "mixed") return difficulty;
  return Object.keys(CLIP_OFFSET_MS).find((d) => CLIP_OFFSET_MS[d] === clipStartOffsetMs) ?? "medium";
}

export function previewPoints(args: {
  difficulty: Difficulty;
  clipStartOffsetMs: number;
  elapsedMs: number;
  currentStreak: number;
  gameMode: GameMode;
}): number {
  const { difficulty, clipStartOffsetMs, elapsedMs, currentStreak, gameMode } = args;
  const tier = tierForElapsed(elapsedMs, gameMode);
  if (tier === null) return 0;
  const base = BASE_POINTS[effectiveDifficulty(difficulty, clipStartOffsetMs)] ?? BASE_POINTS.medium;
  const multipliers = MODE_TIERS[gameMode]?.[1] ?? TIER_MULTIPLIERS;
  const tierPoints = Math.round(base * multipliers[tier - 1]);
  const bonus = gameMode === "streak" ? (STREAK_MILESTONE_BONUS[currentStreak + 1] ?? 0) : 0;
  return Math.round(tierPoints * streakMultiplier(currentStreak)) + bonus;
}
