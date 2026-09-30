import type { ClientMessage } from "../types";
import { FATAL_ERRORS, type Connection } from "./room-state";

// One live socket (room or quick match): the server's auth handshake plus
// automatic reconnects. Framework-free so it can be tested with a fake socket.

export interface SocketLike {
  send(data: string): void;
  close(code?: number): void;
  onopen: (() => void) | null;
  onmessage: ((event: { data: string }) => void) | null;
  onclose: ((event: { code: number }) => void) | null;
}

/** Waits before each retry after an unexpected drop; the last one repeats. */
export const BACKOFF_MS = [1000, 2000, 4000, 8000, 16000, 30000];

const CLOSE_NORMAL = 1000; // the server ended it on purpose (left, finished quick match, fatal error)
const CLOSE_UNAUTHORIZED = 4401;
const CLOSE_NOT_FOUND = 4404;

export interface LiveSocketOptions<M> {
  url: string;
  token: () => string | null;
  renewToken: () => Promise<string | null>;
  onMessage: (message: M) => void;
  onConnection: (connection: Connection) => void;
  onFatal: (code: string, message: string) => void;
  connect?: (url: string) => SocketLike;
}

export class LiveSocket<M extends { type: string }> {
  private ws: SocketLike | null = null;
  /** The server answered the auth message, so sends are accepted. */
  private ready = false;
  private attempt = 0;
  private renewed = false;
  private stopped = false;
  private retry: ReturnType<typeof setTimeout> | null = null;

  constructor(private readonly options: LiveSocketOptions<M>) {}

  start() {
    this.open();
  }

  /** Dropped while (re)connecting — the snapshot after reconnecting shows where things stand. */
  send(message: ClientMessage) {
    if (this.ready) this.ws?.send(JSON.stringify(message));
  }

  stop() {
    this.stopped = true;
    if (this.retry) clearTimeout(this.retry);
    const ws = this.ws;
    this.ws = null;
    ws?.close(CLOSE_NORMAL);
  }

  private open() {
    const connect = this.options.connect ?? ((url: string) => new WebSocket(url) as unknown as SocketLike);
    const ws = connect(this.options.url);
    this.ws = ws;
    this.ready = false;

    ws.onopen = () => ws.send(JSON.stringify({ type: "auth", token: this.options.token() ?? "" }));

    ws.onmessage = (event) => {
      if (this.ws !== ws) return;
      const message = JSON.parse(event.data) as M;
      if (!this.ready) {
        this.ready = true;
        this.attempt = 0;
        this.renewed = false;
        this.options.onConnection("open");
      }
      if (message.type === "error" && FATAL_ERRORS.has((message as unknown as { code: string }).code)) this.stopped = true;
      this.options.onMessage(message);
    };

    ws.onclose = (event) => {
      if (this.ws !== ws) return; // an older socket
      this.ws = null;
      this.ready = false;
      if (this.stopped || event.code === CLOSE_NORMAL || event.code === CLOSE_NOT_FOUND) return;
      if (event.code === CLOSE_UNAUTHORIZED) {
        void this.reauthenticate();
        return;
      }
      this.options.onConnection("reconnecting");
      const delay = BACKOFF_MS[Math.min(this.attempt, BACKOFF_MS.length - 1)];
      this.attempt += 1;
      this.retry = setTimeout(() => this.open(), delay);
    };
  }

  private async reauthenticate() {
    const token = this.renewed ? null : await this.options.renewToken();
    this.renewed = true;
    if (this.stopped) return;
    if (token) {
      this.open();
    } else {
      this.stopped = true;
      this.options.onFatal("unauthorized", "Your session has ended — log in again.");
    }
  }
}
