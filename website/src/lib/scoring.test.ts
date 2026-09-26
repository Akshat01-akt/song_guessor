import { describe, expect, test } from "vitest";
import { guessLimitMs, isEndless, levelsFor, previewPoints } from "./scoring";
import type { GameMode } from "./types";

// Same cases as the app's test/checkpoint_scoring_test.dart — the expected
// values are what the backend awarded (medium difficulty), so web, app and
// server can't drift apart.
const points = (mode: GameMode, ms: number, streak = 0) =>
  previewPoints({ difficulty: "medium", clipStartOffsetMs: 5000, elapsedMs: ms, currentStreak: streak, gameMode: mode });

describe("checkpoint scoring", () => {
  test("classic, artist/album guess, streak and lives use the 3-12s levels", () => {
    for (const mode of ["classic", "artist_guess", "album_guess", "lives", "streak"] as GameMode[]) {
      expect(levelsFor(mode)).toEqual([3000, 5000, 7000, 9000, 12000]);
    }
    expect(points("classic", 3000)).toBe(150);
  });

  test("speed scores real guess time within a 10s limit", () => {
    expect(levelsFor("speed")).toEqual([10000]);
    expect(guessLimitMs("speed")).toBe(10000);
    expect(guessLimitMs("classic")).toBe(60000);
    expect(points("speed", 1500)).toBe(225);
    expect(points("speed", 9000)).toBe(75);
    expect(points("speed", 10001)).toBe(0);
  });

  test("progressive uses 0.5-8s stages worth 3x down to 1x", () => {
    expect(levelsFor("progressive")).toEqual([500, 1000, 2000, 4000, 8000]);
    expect(points("progressive", 500)).toBe(450);
    expect(points("progressive", 8000)).toBe(150);
  });

  test("streak mode adds a bonus when the streak reaches a milestone", () => {
    expect(points("streak", 3000, 2)).toBe(165 + 50);
    expect(points("streak", 3000, 3)).toBe(180);
    expect(points("classic", 3000, 2)).toBe(165);
  });

  test("mixed difficulty is resolved from the clip offset", () => {
    const hard = previewPoints({
      difficulty: "mixed",
      clipStartOffsetMs: 12000,
      elapsedMs: 3000,
      currentStreak: 0,
      gameMode: "classic",
    });
    expect(hard).toBe(250);
  });

  test("streak and lives are endless", () => {
    expect(isEndless("streak") && isEndless("lives")).toBe(true);
    expect(isEndless("classic")).toBe(false);
  });
});
