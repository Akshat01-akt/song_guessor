import { describe, expect, it } from "vitest";
import { COMING_SOON, modeLabel, modeMeta, ordinal, timeAgo, topPercent } from "./meta";

describe("timeAgo", () => {
  const now = Date.parse("2026-09-26T12:00:00Z");
  const ago = (s: number) => new Date(now - s * 1000).toISOString();

  it("matches the app's buckets", () => {
    expect(timeAgo(ago(30), now)).toBe("just now");
    expect(timeAgo(ago(5 * 60), now)).toBe("5m ago");
    expect(timeAgo(ago(3 * 3600), now)).toBe("3h ago");
    expect(timeAgo(ago(2 * 86400), now)).toBe("2d ago");
    expect(timeAgo(ago(15 * 86400), now)).toBe("2w ago");
  });
});

describe("topPercent", () => {
  it("keeps one decimal under 10%", () => {
    expect(topPercent(3, 200)).toBe("1.5%");
    expect(topPercent(1, 10)).toBe("10%");
    expect(topPercent(20, 80)).toBe("25%");
    expect(topPercent(1, 50)).toBe("2%");
  });
});

describe("modeMeta", () => {
  it("falls back for unknown keys", () => {
    expect(modeMeta("speed").color).toBe("#c2a261");
    expect(modeMeta("nope").color).toBeDefined();
  });
});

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
