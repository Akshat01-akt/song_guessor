import { afterEach, beforeEach, describe, expect, test, vi } from "vitest";
import { QuizEngine, type ClipPlayer, type EngineApi } from "./quiz-engine";
import type { AnswerResult, GameMode, Quiz, QuizSession } from "./types";

/** Audio that advances with the (fake) clock while playing. */
class FakePlayer implements ClipPlayer {
  loaded: string | null = null;
  failLoad = false;
  playing = false;
  private base = 0;
  private startedAt = 0;

  async load(url: string) {
    if (this.failLoad) throw new Error("no audio");
    this.loaded = url;
  }
  seek(ms: number) {
    this.base = ms;
    this.startedAt = Date.now();
  }
  play() {
    if (!this.playing) this.startedAt = Date.now();
    this.playing = true;
  }
  pause() {
    this.base = this.positionMs;
    this.playing = false;
  }
  stop() {
    this.pause();
  }
  get positionMs() {
    return this.playing ? this.base + (Date.now() - this.startedAt) : this.base;
  }
  get ended() {
    return false;
  }
  dispose() {}
}

const session: QuizSession = {
  id: "s1",
  quiz_id: "q1",
  score: 0,
  correct_answers: 0,
  wrong_answers: 0,
  best_streak: 0,
  started_at: "",
  completed_at: null,
};

function makeQuiz(mode: GameMode = "classic", questions = 2): Quiz {
  return {
    id: "q1",
    name: null,
    source_type: "random",
    difficulty: "medium",
    game_mode: mode,
    question_count: questions,
    questions: Array.from({ length: questions }, (_, i) => ({
      id: `question-${i}`,
      position: i,
      clip_preview_url: `https://audio/${i}.m4a`,
      clip_start_offset_ms: 5000,
      options: [
        { id: `a${i}`, title: "A", artist_name: null, album: null, artwork_url: null },
        { id: `b${i}`, title: "B", artist_name: null, album: null, artwork_url: null },
      ],
    })),
  };
}

const result = (over: Partial<AnswerResult> = {}): AnswerResult => ({
  is_correct: true,
  correct_song_id: "a0",
  tier: 1,
  points_awarded: 150,
  current_streak: 1,
  session_score: 150,
  game_over: false,
  ...over,
});

let player: FakePlayer;
let api: { [K in keyof EngineApi]: ReturnType<typeof vi.fn> };

/** Fires a guess and lets the answer request settle — selectOption itself only
 *  resolves after the reveal pause, which needs the clock to move. */
async function guess(e: QuizEngine, songId: string) {
  void e.selectOption(songId);
  await vi.advanceTimersByTimeAsync(0);
}

function engine(mode: GameMode = "classic", questions = 2) {
  return new QuizEngine(makeQuiz(mode, questions), { api: api as unknown as EngineApi, player });
}

beforeEach(() => {
  vi.useFakeTimers();
  player = new FakePlayer();
  api = {
    startSession: vi.fn(async () => session),
    submitAnswer: vi.fn(async () => result()),
    complete: vi.fn(async () => ({ ...session, score: 150, completed_at: "now" })),
  };
});

afterEach(() => vi.useRealTimers());

describe("QuizEngine", () => {
  test("waits in 'ready' until begin(), then starts a session and plays the first clip", async () => {
    const e = engine();
    expect(e.state.phase).toBe("ready");
    expect(api.startSession).not.toHaveBeenCalled();

    await e.begin();

    expect(api.startSession).toHaveBeenCalledWith("q1");
    expect(e.state.phase).toBe("playing");
    expect(player.loaded).toBe("https://audio/0.m4a");
    expect(player.playing).toBe(true);
  });

  test("a failed session start moves to the error phase with the message", async () => {
    api.startSession.mockRejectedValueOnce(new Error("You've already played today's Daily Challenge"));
    const e = engine();
    await e.begin();
    expect(e.state.phase).toBe("error");
    expect(e.state.errorMessage).toBe("You've already played today's Daily Challenge");
  });

  test("the clip stops at the current level's length", async () => {
    const e = engine();
    await e.begin();
    await vi.advanceTimersByTimeAsync(3500);
    expect(player.playing).toBe(false);
    expect(e.state.clipPositionMs).toBe(3000);
  });

  test("clip levels only go up", async () => {
    const e = engine();
    await e.begin();
    await e.selectLevel(2);
    expect(e.state.levelIndex).toBe(2);
    await e.selectLevel(1);
    expect(e.state.levelIndex).toBe(2);
  });

  test("classic submits the unlocked level's length as the response time", async () => {
    const e = engine();
    await e.begin();
    await e.selectLevel(1); // 5s level
    await vi.advanceTimersByTimeAsync(800);
    await guess(e, "a0");
    expect(api.submitAnswer).toHaveBeenCalledWith("s1", "question-0", "a0", 5000);
    expect(e.state.phase).toBe("locked");
    expect(e.state.score).toBe(150);
  });

  test("speed submits the real guess time", async () => {
    const e = engine("speed");
    await e.begin();
    await vi.advanceTimersByTimeAsync(1500);
    await guess(e, "a0");
    const responseTime = api.submitAnswer.mock.calls[0][3] as number;
    expect(responseTime).toBeGreaterThanOrEqual(1500);
    expect(responseTime).toBeLessThan(1700);
  });

  test("after the reveal pause it moves on, and completes after the last question", async () => {
    const e = engine("classic", 2);
    await e.begin();
    await guess(e, "a0");
    await vi.advanceTimersByTimeAsync(1400);
    expect(e.state.questionIndex).toBe(1);
    expect(e.state.phase).toBe("playing");

    await guess(e, "a1");
    await vi.advanceTimersByTimeAsync(1400);
    expect(api.complete).toHaveBeenCalledWith("s1");
    expect(e.state.phase).toBe("finished");
    expect(e.state.session?.completed_at).toBe("now");
  });

  test("running out the guess clock submits a miss", async () => {
    const e = engine("speed");
    await e.begin();
    await vi.advanceTimersByTimeAsync(10_100);
    expect(api.submitAnswer).toHaveBeenCalledWith("s1", "question-0", null, 10000);
    expect(e.state.timedOut).toBe(true);
  });

  test("a wrong answer counts against lives, and game over ends the quiz early", async () => {
    api.submitAnswer.mockResolvedValueOnce(result({ is_correct: false, game_over: true, current_streak: 0 }));
    const e = engine("lives", 5);
    await e.begin();
    await guess(e, "b0");
    expect(e.state.wrongCount).toBe(1);
    await vi.advanceTimersByTimeAsync(1400);
    expect(api.complete).toHaveBeenCalled();
    expect(e.state.phase).toBe("finished");
    expect(e.state.gameOver).toBe(true);
  });

  test("progressive steps to the next stage 2s after one ends, and misses 5s after the last", async () => {
    const e = engine("progressive");
    await e.begin();
    // 0.5s stage plays, then a 2s pause → stage 2
    await vi.advanceTimersByTimeAsync(500 + 2000 + 200);
    expect(e.state.levelIndex).toBe(1);

    // stages 2-5 (1+2+4+8s) each followed by the pause, then the 5s final window
    await vi.advanceTimersByTimeAsync(1000 + 2000 + 2000 + 2000 + 4000 + 2000 + 8000 + 5000 + 600);
    expect(api.submitAnswer).toHaveBeenCalledWith("s1", "question-0", null, 8000);
  });

  test("a clip that fails to load still lets the player guess", async () => {
    player.failLoad = true;
    const e = engine();
    await e.begin();
    expect(e.state.phase).toBe("playing");
    expect(e.state.audioUnavailable).toBe(true);
    await guess(e, "a0");
    expect(api.submitAnswer).toHaveBeenCalled();
  });

  test("notifies subscribers on every state change", async () => {
    const e = engine();
    const listener = vi.fn();
    e.subscribe(listener);
    await e.begin();
    expect(listener).toHaveBeenCalled();
  });
});
