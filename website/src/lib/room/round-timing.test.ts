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
