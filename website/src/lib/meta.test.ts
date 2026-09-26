import { describe, expect, it } from "vitest";
import { modeMeta, timeAgo, topPercent } from "./meta";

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
