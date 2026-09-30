"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { HtmlClipPlayer } from "../use-quiz-engine";
import type { LiveRound } from "./room-state";

// Rejoining this long after the clip started means a reconnect: skip ahead so
// the audio matches everyone else. A shorter delay is a slow load — start from
// the top and measure the guess from then (the server allows up to 1.5 s).
const CATCH_UP_AFTER_MS = 1500;

type Status = { questionId: string | null; startedAt: number | null; playing: boolean; blocked: boolean; unavailable: boolean };
const IDLE: Status = { questionId: null, startedAt: null, playing: false, blocked: false, unavailable: false };

/** Loads each round's clip during the countdown and starts it on schedule. */
export function useRoundAudio(round: LiveRound | null, live: boolean) {
  const playerRef = useRef<HtmlClipPlayer | null>(null);
  const [status, setStatus] = useState<Status>(IDLE);

  useEffect(() => {
    const player = new HtmlClipPlayer();
    playerRef.current = player;
    return () => player.dispose();
  }, []);

  const questionId = round?.question.id ?? null;
  const url = round?.question.clip_preview_url ?? null;
  const offset = round?.question.clip_start_offset_ms ?? 0;
  const clipStartsAt = round?.clipStartsAt ?? 0;

  useEffect(() => {
    const player = playerRef.current;
    if (!player || !live || !questionId || !url) return;
    let cancelled = false;
    let timer: ReturnType<typeof setTimeout> | undefined;
    player.load(url).then(
      () => {
        if (cancelled) return;
        timer = setTimeout(async () => {
          const late = Date.now() - clipStartsAt;
          const skip = late > CATCH_UP_AFTER_MS ? late : 0;
          player.seek(offset + skip);
          const started = await player.tryPlay();
          if (!cancelled) setStatus({ questionId, startedAt: started ? Date.now() - skip : null, playing: started, blocked: !started, unavailable: false });
        }, Math.max(0, clipStartsAt - Date.now()));
      },
      () => {
        if (!cancelled) setStatus({ ...IDLE, questionId, unavailable: true });
      },
    );
    return () => {
      cancelled = true;
      clearTimeout(timer);
      player.stop();
    };
  }, [live, questionId, url, offset, clipStartsAt]);

  const current = status.questionId === questionId && live ? status : IDLE;

  return {
    /** Call from a click so the browser allows the clips to play later. */
    unlock: useCallback(() => playerRef.current?.unlock(), []),
    /** Retry after the browser blocked autoplay. */
    resume: useCallback(async () => {
      const started = (await playerRef.current?.tryPlay()) ?? false;
      if (started) setStatus((s) => ({ ...s, playing: true, blocked: false, startedAt: s.startedAt ?? Date.now() }));
    }, []),
    playing: current.playing,
    blocked: current.blocked,
    unavailable: current.unavailable,
    startedAt: current.startedAt,
  };
}
