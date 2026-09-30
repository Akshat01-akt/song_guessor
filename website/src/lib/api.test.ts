import { beforeEach, describe, expect, test, vi } from "vitest";
import { api, ApiError, tokens, wsUrl } from "./api";

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

beforeEach(() => {
  const store = new Map<string, string>();
  vi.stubGlobal("localStorage", {
    getItem: (k: string) => store.get(k) ?? null,
    setItem: (k: string, v: string) => store.set(k, v),
    removeItem: (k: string) => store.delete(k),
  });
  tokens.save({ access_token: "old", refresh_token: "r1", token_type: "bearer" });
});

describe("api client", () => {
  test("refreshes an expired access token once and retries the request", async () => {
    const fetchMock = vi.fn(async (url: URL | string, init?: RequestInit) => {
      const path = String(url);
      if (path.endsWith("/auth/refresh")) return json(200, { access_token: "new", refresh_token: "r2" });
      const auth = (init?.headers as Record<string, string>).Authorization;
      return auth === "Bearer new" ? json(200, { ok: true }) : json(401, { detail: "expired" });
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(api("/users/me")).resolves.toEqual({ ok: true });
    expect(tokens.access()).toBe("new");
    expect(tokens.refresh()).toBe("r2");
  });

  test("concurrent 401s share a single refresh call", async () => {
    let refreshCalls = 0;
    vi.stubGlobal(
      "fetch",
      vi.fn(async (url: URL | string, init?: RequestInit) => {
        if (String(url).endsWith("/auth/refresh")) {
          refreshCalls++;
          return json(200, { access_token: "new", refresh_token: "r2" });
        }
        const auth = (init?.headers as Record<string, string>).Authorization;
        return auth === "Bearer new" ? json(200, {}) : json(401, {});
      }),
    );

    await Promise.all([api("/users/me"), api("/users/me/stats"), api("/users/me/history")]);
    expect(refreshCalls).toBe(1);
  });

  test("surfaces FastAPI validation errors as a readable message", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => json(422, { detail: [{ msg: "value is not a valid email" }] })));
    await expect(api("/auth/login", { method: "POST", body: {} })).rejects.toEqual(
      new ApiError("value is not a valid email", 422),
    );
  });
});

describe("wsUrl", () => {
  test("turns the API base into a socket URL", () => {
    expect(wsUrl("/ws/quick-match", "http://localhost:8000/api/v1")).toBe("ws://localhost:8000/api/v1/ws/quick-match");
    expect(wsUrl("/ws/rooms/ABC234", "https://api.songzy.app/api/v1")).toBe("wss://api.songzy.app/api/v1/ws/rooms/ABC234");
  });
});
