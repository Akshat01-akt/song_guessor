import type { TokenPair } from "./types";

export const API_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8000/api/v1";

const ACCESS_KEY = "sg.access";
const REFRESH_KEY = "sg.refresh";

function read(key: string): string | null {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
}

export const tokens = {
  access: () => read(ACCESS_KEY),
  refresh: () => read(REFRESH_KEY),
  save(pair: TokenPair) {
    try {
      localStorage.setItem(ACCESS_KEY, pair.access_token);
      localStorage.setItem(REFRESH_KEY, pair.refresh_token);
    } catch {
      /* storage blocked — the session just won't survive a reload */
    }
  },
  clear() {
    try {
      localStorage.removeItem(ACCESS_KEY);
      localStorage.removeItem(REFRESH_KEY);
    } catch {
      /* nothing to clear */
    }
  },
};

export class ApiError extends Error {
  constructor(
    message: string,
    readonly status: number,
  ) {
    super(message);
  }
}

/** Called when the refresh token is rejected — the auth provider logs out. */
let onSessionExpired: () => void = () => {};
export function setSessionExpiredHandler(handler: () => void) {
  onSessionExpired = handler;
}

// Shared so several requests hitting 401 at once trigger a single refresh
// (same guard as the app's dio_client.dart).
let refreshing: Promise<string | null> | null = null;

async function refreshAccessToken(): Promise<string | null> {
  const refreshToken = tokens.refresh();
  if (!refreshToken) return null;
  try {
    const res = await fetch(`${API_URL}/auth/refresh`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refresh_token: refreshToken }),
    });
    if (res.status === 401) {
      tokens.clear();
      onSessionExpired();
      return null;
    }
    if (!res.ok) return null;
    const pair = (await res.json()) as TokenPair;
    tokens.save(pair);
    return pair.access_token;
  } catch {
    return null; // network blip — keep the tokens, the request just fails
  }
}

/** A new access token (shared with any refresh already running); null once the session is over. */
export function renewAccessToken(): Promise<string | null> {
  refreshing ??= refreshAccessToken().finally(() => (refreshing = null));
  return refreshing;
}

/** Socket URL for a backend path: http→ws, https→wss. */
export function wsUrl(path: string, base = API_URL): string {
  return base.replace(/^http/, "ws") + path;
}

/** FastAPI errors are `{detail: string}` or, for validation, `{detail: [{msg}]}`. */
async function errorMessage(res: Response): Promise<string> {
  try {
    const body = await res.json();
    if (typeof body.detail === "string") return body.detail;
    if (Array.isArray(body.detail) && body.detail[0]?.msg) return String(body.detail[0].msg);
  } catch {
    /* not JSON */
  }
  if (res.status === 429) return "Too many requests — wait a moment and try again.";
  return `Something went wrong (${res.status}).`;
}

type Options = { method?: string; body?: unknown; query?: Record<string, string | number | undefined> };

export async function api<T>(path: string, { method = "GET", body, query }: Options = {}): Promise<T> {
  const url = new URL(`${API_URL}${path}`);
  for (const [k, v] of Object.entries(query ?? {})) if (v !== undefined) url.searchParams.set(k, String(v));

  const send = (token: string | null) =>
    fetch(url, {
      method,
      headers: {
        ...(body === undefined ? {} : { "Content-Type": "application/json" }),
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    });

  let res: Response;
  try {
    res = await send(tokens.access());
    if (res.status === 401 && !path.startsWith("/auth/")) {
      const fresh = await renewAccessToken();
      if (fresh) res = await send(fresh);
    }
  } catch {
    throw new ApiError("Can't reach the server — check your connection.", 0);
  }

  if (!res.ok) throw new ApiError(await errorMessage(res), res.status);
  if (res.status === 204) return undefined as T;
  return (await res.json()) as T;
}

export function errorText(error: unknown): string {
  return error instanceof Error ? error.message : "Something went wrong.";
}
