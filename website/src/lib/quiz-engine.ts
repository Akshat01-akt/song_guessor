import { guessLimitMs, levelsFor } from "./scoring";
import type { AnswerResult, Quiz, QuizSession } from "./types";

// Port of the app's QuizPlayNotifier (lib/features/quiz/presentation/
// quiz_play_notifier.dart). Framework-free so the rules can be unit-tested;
// the React side subscribes via useQuizEngine.

export type QuizPhase = "ready" | "starting" | "playing" | "locked" | "finished" | "error";

export interface QuizState {
  phase: QuizPhase;
  session: QuizSession | null;
  questionIndex: number;
  /** Guess clock for the current question. */
  elapsedMs: number;
  levelIndex: number;
  /** How far into the current clip level playback is. */
  clipPositionMs: number;
  isClipPlaying: boolean;
  score: number;
  streak: number;
  /** Wrong answers + misses — drives the lives display. */
  wrongCount: number;
  /** Streak/lives: the backend reported the player is out. */
  gameOver: boolean;
  selectedOptionId: string | null;
  lastResult: AnswerResult | null;
  /** Locked with no selection: the guess clock ran out. */
  timedOut: boolean;
  audioUnavailable: boolean;
  errorMessage: string | null;
}

export interface ClipPlayer {
  load(url: string): Promise<void>;
  seek(ms: number): void;
  play(): void;
  pause(): void;
  stop(): void;
  readonly positionMs: number;
  readonly playing: boolean;
  readonly ended: boolean;
  dispose(): void;
}

export interface EngineApi {
  startSession(quizId: string): Promise<QuizSession>;
  submitAnswer(sessionId: string, questionId: string, selectedSongId: string | null, responseTimeMs: number): Promise<AnswerResult>;
  complete(sessionId: string): Promise<QuizSession>;
}

const TICK_MS = 100;
const PROGRESSIVE_STAGE_PAUSE_MS = 2000;
const PROGRESSIVE_FINAL_WINDOW_MS = 5000;
const REVEAL_MS = 1400;
const REVEAL_AFTER_TIMEOUT_MS = 2500;

const message = (e: unknown) => (e instanceof Error ? e.message : "Something went wrong.");

export class QuizEngine {
  state: QuizState = {
    phase: "ready",
    session: null,
    questionIndex: 0,
    elapsedMs: 0,
    levelIndex: 0,
    clipPositionMs: 0,
    isClipPlaying: false,
    score: 0,
    streak: 0,
    wrongCount: 0,
    gameOver: false,
    selectedOptionId: null,
    lastResult: null,
    timedOut: false,
    audioUnavailable: false,
    errorMessage: null,
  };

  readonly levels: number[];
  private readonly listeners = new Set<() => void>();
  private ticker: ReturnType<typeof setInterval> | null = null;
  private questionStartedAt = 0;
  /** Progressive only: when the current stage finished playing. */
  private levelEndedAt: number | null = null;
  private disposed = false;

  constructor(
    readonly quiz: Quiz,
    private readonly deps: { api: EngineApi; player: ClipPlayer },
  ) {
    this.levels = levelsFor(quiz.game_mode);
  }

  get question() {
    return this.quiz.questions[this.state.questionIndex];
  }
  get clipLengthMs() {
    return this.levels[this.state.levelIndex];
  }
  private get currentPhase(): QuizPhase {
    return this.state.phase;
  }
  private get isLastQuestion() {
    return this.state.questionIndex === this.quiz.questions.length - 1;
  }
  private get clipStart() {
    return this.question.clip_start_offset_ms;
  }

  subscribe(listener: () => void) {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  private set(patch: Partial<QuizState>) {
    if (this.disposed) return;
    this.state = { ...this.state, ...patch };
    this.listeners.forEach((l) => l());
  }

  /** Called once the player confirms "Ready?" — only then is a session (and a Daily attempt) used. */
  async begin() {
    if (this.state.phase !== "ready") return;
    this.set({ phase: "starting" });
    try {
      const session = await this.deps.api.startSession(this.quiz.id);
      this.set({ session });
      await this.playCurrentClip();
    } catch (e) {
      this.set({ phase: "error", errorMessage: message(e) });
    }
  }

  private async playCurrentClip() {
    this.stopTicker();
    this.set({
      phase: "playing",
      elapsedMs: 0,
      levelIndex: 0,
      clipPositionMs: 0,
      isClipPlaying: false,
      selectedOptionId: null,
      lastResult: null,
      timedOut: false,
      audioUnavailable: false,
    });
    this.questionStartedAt = Date.now();
    this.ticker = setInterval(() => this.tick(), TICK_MS);

    try {
      await this.deps.player.load(this.question.clip_preview_url);
      this.restartClip();
      // Speed scores real guess time — start the clock when the audio does.
      if (this.quiz.game_mode === "speed") this.questionStartedAt = Date.now();
    } catch {
      // Keep the question running so the player can still guess from the options.
      this.set({ audioUnavailable: true });
    }
  }

  private restartClip() {
    this.levelEndedAt = null;
    this.deps.player.seek(this.clipStart);
    this.deps.player.play();
    this.set({ clipPositionMs: 0, isClipPlaying: true });
  }

  private tick() {
    if (this.state.phase !== "playing") return;
    const now = Date.now();
    const elapsed = now - this.questionStartedAt;
    if (elapsed >= guessLimitMs(this.quiz.game_mode)) {
      this.stopTicker();
      void this.selectOption(null);
      return;
    }

    if (this.quiz.game_mode === "progressive" && this.levelEndedAt !== null) {
      const sinceEnd = now - this.levelEndedAt;
      const isLastLevel = this.state.levelIndex === this.levels.length - 1;
      if (!isLastLevel && sinceEnd >= PROGRESSIVE_STAGE_PAUSE_MS) {
        void this.selectLevel(this.state.levelIndex + 1);
        return;
      }
      if (isLastLevel && sinceEnd >= PROGRESSIVE_FINAL_WINDOW_MS) {
        this.stopTicker();
        void this.selectOption(null);
        return;
      }
    }

    const player = this.deps.player;
    let clipPositionMs = this.state.clipPositionMs;
    let isClipPlaying = player.playing;
    if (isClipPlaying) {
      clipPositionMs = player.positionMs - this.clipStart;
      if (clipPositionMs >= this.clipLengthMs || player.ended) {
        // Stop at the level's length and rewind, so the next play replays the same window.
        player.pause();
        player.seek(this.clipStart);
        clipPositionMs = this.clipLengthMs;
        isClipPlaying = false;
        this.levelEndedAt = now;
      }
    }
    this.set({
      elapsedMs: elapsed,
      clipPositionMs: Math.min(Math.max(clipPositionMs, 0), this.clipLengthMs),
      isClipPlaying,
    });
  }

  /** Pause, resume mid-clip, or replay the level from the start once it finished. Unlimited replays. */
  togglePlayback() {
    if (this.state.phase !== "playing" || this.state.audioUnavailable) return;
    const player = this.deps.player;
    if (player.playing) {
      player.pause();
      this.set({ isClipPlaying: false });
    } else if (this.state.clipPositionMs >= this.clipLengthMs) {
      this.restartClip();
    } else {
      player.play();
      this.set({ isClipPlaying: true });
    }
  }

  /** Unlock a longer level and play it from the start. Levels only go up — points are for the longest clip heard. */
  async selectLevel(levelIndex: number) {
    if (this.state.phase !== "playing" || levelIndex <= this.state.levelIndex || levelIndex >= this.levels.length) return;
    this.set({ levelIndex });
    if (!this.state.audioUnavailable) this.restartClip();
  }

  /** `songId` null = automatic miss (the guess clock ran out). */
  async selectOption(songId: string | null) {
    if (this.state.phase !== "playing" || !this.state.session) return;
    const guessTimeMs = Date.now() - this.questionStartedAt;
    this.stopTicker();
    this.deps.player.stop();
    this.set({ phase: "locked", selectedOptionId: songId, isClipPlaying: false, timedOut: songId === null });

    try {
      const result = await this.deps.api.submitAnswer(
        this.state.session.id,
        this.question.id,
        songId,
        // Speed: real guess time. Otherwise the level's clip length —
        // the backend maps either to the mode's checkpoint tier.
        this.quiz.game_mode === "speed" ? Math.min(guessTimeMs, guessLimitMs("speed")) : this.clipLengthMs,
      );
      this.set({
        lastResult: result,
        score: result.session_score,
        streak: result.current_streak,
        wrongCount: result.is_correct ? this.state.wrongCount : this.state.wrongCount + 1,
        gameOver: result.game_over,
      });
    } catch (e) {
      this.set({ phase: "error", errorMessage: message(e) });
      return;
    }

    // Longer pause on a timeout so there's time to read the revealed answer.
    await new Promise((r) => setTimeout(r, songId === null ? REVEAL_AFTER_TIMEOUT_MS : REVEAL_MS));
    // Read through a getter: TypeScript would otherwise keep the "playing" narrowing from above across the await.
    if (this.currentPhase !== "locked") return; // disposed or errored during the pause
    await this.advance();
  }

  private async advance() {
    const session = this.state.session!;
    if (this.isLastQuestion || this.state.gameOver) {
      try {
        const finalSession = await this.deps.api.complete(session.id);
        this.set({ phase: "finished", session: finalSession });
      } catch (e) {
        this.set({ phase: "error", errorMessage: message(e) });
      }
      return;
    }
    this.set({ questionIndex: this.state.questionIndex + 1 });
    await this.playCurrentClip();
  }

  private stopTicker() {
    if (this.ticker) clearInterval(this.ticker);
    this.ticker = null;
  }

  dispose() {
    this.stopTicker();
    this.deps.player.dispose();
    this.disposed = true;
    this.listeners.clear();
  }
}
