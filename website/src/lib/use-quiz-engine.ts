"use client";

import { useEffect, useState, useSyncExternalStore } from "react";
import { quizApi } from "./endpoints";
import { QuizEngine, type ClipPlayer, type QuizState } from "./quiz-engine";
import type { Quiz } from "./types";

// A zero-length WAV: playing it inside the click that starts the quiz
// "unlocks" the element, so later clip plays aren't blocked by autoplay rules
// (Safari ties permission to the element, not the page).
const SILENCE = "data:audio/wav;base64,UklGRiQAAABXQVZFZm10IBAAAAABAAEARKwAAIhYAQACABAAZGF0YQAAAAA=";
const LOAD_TIMEOUT_MS = 10_000;

export class HtmlClipPlayer implements ClipPlayer {
  private audio = new Audio();

  constructor() {
    this.audio.preload = "auto";
  }

  /** Call synchronously from a click handler. */
  unlock() {
    this.audio.src = SILENCE;
    this.audio.play().catch(() => {});
  }

  load(url: string) {
    const audio = this.audio;
    return new Promise<void>((resolve, reject) => {
      const done = (ok: boolean) => {
        clearTimeout(timer);
        audio.removeEventListener("canplay", onReady);
        audio.removeEventListener("error", onError);
        if (ok) resolve();
        else reject(new Error("Clip unavailable"));
      };
      const onReady = () => done(true);
      const onError = () => done(false);
      const timer = setTimeout(() => done(false), LOAD_TIMEOUT_MS);
      audio.addEventListener("canplay", onReady);
      audio.addEventListener("error", onError);
      audio.src = url;
      audio.load();
    });
  }

  seek(ms: number) {
    this.audio.currentTime = ms / 1000;
  }
  play() {
    this.audio.play().catch(() => {}); // blocked → shows as paused; the play button retries
  }
  /** Like play(), but reports whether the browser actually started playback (autoplay can block it). */
  async tryPlay(): Promise<boolean> {
    try {
      await this.audio.play();
      return true;
    } catch {
      return false;
    }
  }
  pause() {
    this.audio.pause();
  }
  stop() {
    this.audio.pause();
  }
  get positionMs() {
    return this.audio.currentTime * 1000;
  }
  get playing() {
    return !this.audio.paused;
  }
  get ended() {
    return this.audio.ended;
  }
  dispose() {
    this.audio.pause();
    this.audio.removeAttribute("src");
    this.audio.load();
  }
}

const noop = () => () => {};

/** One engine per quiz page; created client-side only (it owns an Audio element). */
export function useQuizEngine(quiz: Quiz | undefined) {
  const [engine, setEngine] = useState<{ engine: QuizEngine; player: HtmlClipPlayer } | null>(null);

  useEffect(() => {
    if (!quiz) return;
    const player = new HtmlClipPlayer();
    const created = { engine: new QuizEngine(quiz, { api: quizApi, player }), player };
    // eslint-disable-next-line react-hooks/set-state-in-effect -- the engine owns browser-only audio, so it's created after mount
    setEngine(created);
    return () => created.engine.dispose();
  }, [quiz]);

  const state = useSyncExternalStore<QuizState | null>(
    engine ? (cb) => engine.engine.subscribe(cb) : noop,
    () => engine?.engine.state ?? null,
    () => null,
  );

  return {
    engine: engine?.engine ?? null,
    state,
    /** Start the quiz from a click (unlocks audio first). */
    begin: () => {
      engine?.player.unlock();
      void engine?.engine.begin();
    },
  };
}
