"use client";

import { useCallback, useEffect, useReducer, useRef } from "react";
import { renewAccessToken, tokens, wsUrl } from "../api";
import type { ClientMessage, ServerMessage } from "../types";
import { LiveSocket } from "./live-socket";
import { initialRoomState, roomReducer } from "./room-state";

/** Connects to a room for as long as the page is open. */
export function useRoom(code: string) {
  const [state, dispatch] = useReducer(roomReducer, initialRoomState);
  const socketRef = useRef<LiveSocket<ServerMessage> | null>(null);

  useEffect(() => {
    const socket = new LiveSocket<ServerMessage>({
      url: wsUrl(`/ws/rooms/${encodeURIComponent(code)}`),
      token: tokens.access,
      renewToken: renewAccessToken,
      onMessage: (message) => dispatch({ type: "server", message, now: Date.now() }),
      onConnection: (connection) => dispatch({ type: "connection", connection }),
      onFatal: (fatalCode, message) => dispatch({ type: "fatal", code: fatalCode, message }),
    });
    socketRef.current = socket;
    socket.start();
    return () => socket.stop();
  }, [code]);

  const send = useCallback((message: ClientMessage) => socketRef.current?.send(message), []);
  return { state, send, dispatch };
}
