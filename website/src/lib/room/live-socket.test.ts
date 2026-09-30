import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { BACKOFF_MS, LiveSocket, type SocketLike } from "./live-socket";

class FakeSocket implements SocketLike {
  sent: string[] = [];
  closedWith: number | null = null;
  onopen: (() => void) | null = null;
  onmessage: ((event: { data: string }) => void) | null = null;
  onclose: ((event: { code: number }) => void) | null = null;
  send(data: string) {
    this.sent.push(data);
  }
  close(code = 1000) {
    this.closedWith = code;
  }
  // server side
  accept() {
    this.onopen?.();
  }
  push(message: object) {
    this.onmessage?.({ data: JSON.stringify(message) });
  }
  drop(code: number) {
    this.onclose?.({ code });
  }
}

function setup(renewed: Array<string | null> = []) {
  const sockets: FakeSocket[] = [];
  const messages: object[] = [];
  const connections: string[] = [];
  const fatal: string[] = [];
  let token = "t1";
  const socket = new LiveSocket<{ type: string }>({
    url: "ws://x/ws/rooms/ABC234",
    token: () => token,
    renewToken: async () => {
      const next = renewed.shift() ?? null;
      if (next) token = next;
      return next;
    },
    onMessage: (m) => messages.push(m),
    onConnection: (c) => connections.push(c),
    onFatal: (code) => fatal.push(code),
    connect: () => {
      const s = new FakeSocket();
      sockets.push(s);
      return s;
    },
  });
  socket.start();
  return { socket, sockets, messages, connections, fatal };
}

const auth = (s: FakeSocket) => JSON.parse(s.sent[0]);

describe("LiveSocket", () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it("authenticates first and reports the connection open on the first message", () => {
    const { sockets, messages, connections } = setup();
    sockets[0].accept();
    expect(auth(sockets[0])).toEqual({ type: "auth", token: "t1" });
    sockets[0].push({ type: "room_state" });
    expect(connections).toEqual(["open"]);
    expect(messages).toEqual([{ type: "room_state" }]);
  });

  it("only sends once authenticated", () => {
    const { socket, sockets } = setup();
    socket.send({ type: "start" });
    sockets[0].accept();
    expect(sockets[0].sent).toHaveLength(1); // just the auth message
    sockets[0].push({ type: "room_state" });
    socket.send({ type: "start" });
    expect(JSON.parse(sockets[0].sent[1])).toEqual({ type: "start" });
  });

  it("reconnects with backoff after a dropped connection", () => {
    const { sockets, connections } = setup();
    sockets[0].accept();
    sockets[0].push({ type: "room_state" });
    sockets[0].drop(1006);
    expect(connections.at(-1)).toBe("reconnecting");
    vi.advanceTimersByTime(BACKOFF_MS[0] - 1);
    expect(sockets).toHaveLength(1);
    vi.advanceTimersByTime(1);
    expect(sockets).toHaveLength(2);
    sockets[1].drop(1006); // never connected: next delay grows
    vi.advanceTimersByTime(BACKOFF_MS[1]);
    expect(sockets).toHaveLength(3);
    sockets[2].accept();
    sockets[2].push({ type: "room_state" });
    sockets[2].drop(1006); // connected again: delay resets
    vi.advanceTimersByTime(BACKOFF_MS[0]);
    expect(sockets).toHaveLength(4);
  });

  it("does not reconnect after a normal close", () => {
    const { sockets } = setup();
    sockets[0].accept();
    sockets[0].push({ type: "game_over" });
    sockets[0].drop(1000);
    vi.advanceTimersByTime(60_000);
    expect(sockets).toHaveLength(1);
  });

  it("stops after a fatal error", () => {
    const { sockets, messages } = setup();
    sockets[0].accept();
    sockets[0].push({ type: "error", code: "room_full", message: "This room is full" });
    sockets[0].drop(1006);
    vi.advanceTimersByTime(60_000);
    expect(sockets).toHaveLength(1);
    expect(messages).toHaveLength(1);
  });

  it("renews the token once on 4401, then gives up", async () => {
    const { sockets, fatal } = setup(["t2"]);
    sockets[0].accept();
    sockets[0].drop(4401);
    await vi.waitFor(() => expect(sockets).toHaveLength(2));
    sockets[1].accept();
    expect(auth(sockets[1]).token).toBe("t2");
    sockets[1].drop(4401);
    await vi.waitFor(() => expect(fatal).toEqual(["unauthorized"]));
    expect(sockets).toHaveLength(2);
  });

  it("stop() closes the socket and cancels a pending reconnect", () => {
    const { socket, sockets } = setup();
    sockets[0].accept();
    sockets[0].drop(1006);
    socket.stop();
    vi.advanceTimersByTime(60_000);
    expect(sockets).toHaveLength(1);
  });
});
