"use client";

import clsx from "clsx";
import { Check, Flame, Heart, Lock, Music2, Pause, Play, VolumeX, X } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useEffect } from "react";
import { Equalizer } from "@/components/ui/dialog";
import { AnimatedNumber } from "@/components/ui/misc";
import { GAME_MODES } from "@/lib/meta";
import type { QuizEngine, QuizState } from "@/lib/quiz-engine";
import { guessLimitMs, MAX_LIVES, previewPoints } from "@/lib/scoring";
import type { QuizOption } from "@/lib/types";

const formatLength = (ms: number) => (ms % 1000 === 0 ? `${ms / 1000}s` : `${ms / 1000}s`);

export function QuizGameplay({ engine, state }: { engine: QuizEngine; state: QuizState }) {
  const quiz = engine.quiz;
  const question = engine.question;
  const mode = GAME_MODES[quiz.game_mode];
  const locked = state.phase === "locked";
  const correct = state.lastResult ? question.options.find((o) => o.id === state.lastResult!.correct_song_id) : undefined;

  // Web extra: 1-4 picks an option, space plays/pauses.
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.target instanceof HTMLInputElement) return;
      if (e.key === " ") {
        e.preventDefault();
        engine.togglePlayback();
      }
      const n = Number(e.key);
      if (n >= 1 && n <= question.options.length) void engine.selectOption(question.options[n - 1].id);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [engine, question]);

  return (
    <motion.div key={question.id} initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.35, ease: [0.22, 1, 0.36, 1] }}>
      <div className="flex items-center justify-between gap-3">
        <Pill>
          <Flame className={clsx("size-4", state.streak > 0 ? "text-[#c27f64]" : "text-muted")} />
          <span className="tabular-nums">{state.streak}</span>
        </Pill>
        {quiz.game_mode === "lives" ? (
          <Pill>
            {Array.from({ length: MAX_LIVES }, (_, i) => (
              <motion.span key={i} animate={{ scale: i < MAX_LIVES - state.wrongCount ? 1 : 0.8, opacity: i < MAX_LIVES - state.wrongCount ? 1 : 0.3 }}>
                <Heart className="size-4 fill-[#b87c83] text-[#b87c83]" />
              </motion.span>
            ))}
          </Pill>
        ) : null}
        <Pill>
          <span className="text-muted">Score</span>
          <AnimatedNumber value={state.score} className="font-semibold text-fg" />
        </Pill>
      </div>

      <GuessTimer elapsedMs={state.elapsedMs} limitMs={guessLimitMs(quiz.game_mode)} locked={locked} />

      <ClipStage playing={state.isClipPlaying} revealed={!!state.lastResult} audioUnavailable={state.audioUnavailable} color={mode.color} correct={correct} />

      <PlayerBar
        playing={state.isClipPlaying}
        positionMs={state.clipPositionMs}
        lengthMs={engine.clipLengthMs}
        disabled={locked || state.audioUnavailable}
        onToggle={() => engine.togglePlayback()}
      />

      {/* Speed has a single level — nothing to pick. */}
      {engine.levels.length > 1 ? <LevelSelector engine={engine} state={state} /> : null}

      <div className="mt-6 space-y-2.5">
        {question.options.map((option, i) => (
          <OptionTile
            key={option.id}
            index={i}
            label={labelFor(quiz.game_mode, option)}
            status={statusFor(state, option.id)}
            points={state.lastResult?.is_correct && option.id === state.lastResult.correct_song_id ? state.lastResult.points_awarded : null}
            disabled={state.phase !== "playing"}
            onClick={() => void engine.selectOption(option.id)}
          />
        ))}
      </div>

      {/* Touch screens have no keyboard to hint at. */}
      <p className="mt-4 hidden text-center text-xs text-muted [@media(hover:hover)]:block">
        Press <kbd className="rounded border border-line bg-surface px-1.5 font-sans">1</kbd>–
        <kbd className="rounded border border-line bg-surface px-1.5 font-sans">{question.options.length}</kbd> to answer ·{" "}
        <kbd className="rounded border border-line bg-surface px-1.5 font-sans">Space</kbd> to play/pause
      </p>

      <AnimatePresence>
        {state.timedOut && state.lastResult ? (
          <motion.p initial={{ opacity: 0 }} animate={{ opacity: 1 }} className="mt-4 text-center text-sm text-muted">
            Time&apos;s up!
          </motion.p>
        ) : null}
      </AnimatePresence>
    </motion.div>
  );
}

/** What the player is guessing: the artist, the album, or the song. */
export function labelFor(mode: string, option: QuizOption) {
  if (mode === "artist_guess") return option.artist_name ?? option.title;
  if (mode === "album_guess") return option.album ?? option.title;
  return option.artist_name ? `${option.title} — ${option.artist_name}` : option.title;
}

export type OptionStatus = "default" | "selected" | "correct" | "wrong";
function statusFor(state: QuizState, optionId: string): OptionStatus {
  const result = state.lastResult;
  if (!result) return optionId === state.selectedOptionId ? "selected" : "default";
  if (optionId === result.correct_song_id) return "correct";
  if (optionId === state.selectedOptionId) return "wrong";
  return "default";
}

export function Pill({ children }: { children: React.ReactNode }) {
  return <span className="inline-flex items-center gap-1.5 rounded-full border border-line bg-surface px-3 py-1.5 text-sm">{children}</span>;
}

function GuessTimer({ elapsedMs, limitMs, locked }: { elapsedMs: number; limitMs: number; locked: boolean }) {
  const left = Math.max(0, limitMs - elapsedMs);
  const fraction = left / limitMs;
  const urgent = !locked && left < 10_000;
  return (
    <div className="mt-5 flex items-center gap-3">
      <div className="h-1.5 flex-1 overflow-hidden rounded-full bg-surface-2">
        <motion.div
          className="h-full rounded-full"
          style={{ background: urgent ? "var(--danger)" : "var(--primary)" }}
          animate={{ width: `${locked ? fraction * 100 : fraction * 100}%` }}
          transition={{ duration: 0.1, ease: "linear" }}
        />
      </div>
      <span className={clsx("w-16 text-right text-xs tabular-nums", urgent ? "text-danger" : "text-muted")}>
        {locked ? "Done" : `${Math.ceil(left / 1000)}s left`}
      </span>
    </div>
  );
}

export function ClipStage({
  playing,
  revealed,
  audioUnavailable,
  color,
  correct,
}: {
  playing: boolean;
  revealed: boolean;
  audioUnavailable: boolean;
  color: string;
  correct?: QuizOption;
}) {
  return (
    <div className="relative mx-auto mt-8 grid aspect-square w-full max-w-[260px] place-items-center">
      {/* soft pulse while the clip plays */}
      <AnimatePresence>
        {playing && !revealed ? (
          <motion.span
            className="absolute inset-0 rounded-[2rem]"
            style={{ background: `color-mix(in srgb, ${color} 18%, transparent)` }}
            initial={{ opacity: 0, scale: 0.9 }}
            animate={{ opacity: [0.5, 0.15, 0.5], scale: [0.96, 1.04, 0.96] }}
            exit={{ opacity: 0 }}
            transition={{ duration: 2.4, repeat: Infinity, ease: "easeInOut" }}
          />
        ) : null}
      </AnimatePresence>

      <AnimatePresence mode="wait">
        {revealed ? (
          <motion.div
            key="revealed"
            initial={{ opacity: 0, rotateY: -70, scale: 0.9 }}
            animate={{ opacity: 1, rotateY: 0, scale: 1 }}
            transition={{ duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
            className="relative flex size-full flex-col overflow-hidden rounded-[2rem] border border-line bg-surface shadow-soft"
          >
            {correct?.artwork_url ? (
              // eslint-disable-next-line @next/next/no-img-element -- remote artwork from the music provider
              <img src={correct.artwork_url.replace("100x100", "600x600")} alt="" className="absolute inset-0 size-full object-cover" />
            ) : (
              <div className="absolute inset-0 grid place-items-center bg-surface-2">
                <Music2 className="size-16 text-muted" />
              </div>
            )}
            <div className="relative mt-auto bg-gradient-to-t from-black/80 via-black/50 to-transparent p-4 pt-12 text-white">
              <p className="line-clamp-2 font-display text-lg leading-tight">{correct?.title ?? "Unknown title"}</p>
              {correct?.artist_name ? <p className="text-sm opacity-80">{correct.artist_name}</p> : null}
            </div>
          </motion.div>
        ) : (
          <motion.div
            key="hidden"
            exit={{ opacity: 0, rotateY: 70, scale: 0.9 }}
            transition={{ duration: 0.25 }}
            className="relative grid size-[82%] place-items-center rounded-[2rem] border border-line bg-surface shadow-soft"
          >
            {audioUnavailable ? (
              <div className="flex flex-col items-center gap-2 px-6 text-center text-sm text-muted">
                <VolumeX className="size-8" />
                Audio unavailable — guess from the options.
              </div>
            ) : (
              <div className="flex flex-col items-center gap-3">
                <div className="scale-[2.2]">
                  <Equalizer playing={playing} color={color} />
                </div>
                <p className="mt-6 text-xs uppercase tracking-[0.2em] text-muted">{playing ? "Listening" : "Paused"}</p>
              </div>
            )}
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}

function PlayerBar(props: { playing: boolean; positionMs: number; lengthMs: number; disabled: boolean; onToggle: () => void }) {
  const { playing, positionMs, lengthMs, disabled, onToggle } = props;
  return (
    <div className="mt-8 flex items-center gap-4 rounded-2xl border border-line bg-surface p-3 shadow-soft">
      <motion.button
        whileTap={{ scale: 0.92 }}
        onClick={onToggle}
        disabled={disabled}
        aria-label={playing ? "Pause clip" : "Play clip"}
        className="grid size-11 shrink-0 place-items-center rounded-full bg-primary text-primary-fg disabled:opacity-40"
      >
        {playing ? <Pause className="size-5 fill-current" /> : <Play className="ml-0.5 size-5 fill-current" />}
      </motion.button>
      <div className="h-1.5 flex-1 overflow-hidden rounded-full bg-surface-2">
        <div className="h-full rounded-full bg-primary transition-[width] duration-100 ease-linear" style={{ width: `${(positionMs / lengthMs) * 100}%` }} />
      </div>
      <span className="w-20 text-right text-xs tabular-nums text-muted">
        {(positionMs / 1000).toFixed(1)}s / {formatLength(lengthMs)}
      </span>
    </div>
  );
}

function LevelSelector({ engine, state }: { engine: QuizEngine; state: QuizState }) {
  const quiz = engine.quiz;
  const isProgressive = quiz.game_mode === "progressive";
  const locked = state.phase === "locked";
  const pointsFor = (i: number) =>
    previewPoints({
      difficulty: quiz.difficulty,
      clipStartOffsetMs: engine.question.clip_start_offset_ms,
      elapsedMs: engine.levels[i],
      currentStreak: state.streak,
      gameMode: quiz.game_mode,
    });

  return (
    <div className="mt-5">
      <div className="grid grid-cols-5 gap-2">
        {engine.levels.map((ms, i) => {
          const unlocked = i <= state.levelIndex;
          const current = i === state.levelIndex;
          const canUnlock = !locked && i > state.levelIndex;
          return (
            <motion.button
              key={ms}
              whileHover={canUnlock ? { y: -2 } : undefined}
              whileTap={canUnlock ? { scale: 0.96 } : undefined}
              disabled={!canUnlock}
              onClick={() => void engine.selectLevel(i)}
              className={clsx(
                "relative flex flex-col items-center rounded-xl border px-1 py-2 text-center transition-colors",
                current ? "border-primary bg-[color-mix(in_srgb,var(--primary)_12%,var(--surface))]" : unlocked ? "border-line bg-surface-2" : "border-line bg-surface",
                canUnlock ? "hover:border-primary/60" : "cursor-default",
              )}
            >
              <span className="text-sm font-semibold tabular-nums text-fg">{formatLength(ms)}</span>
              <span className="text-[11px] tabular-nums text-muted">{pointsFor(i)} pts</span>
              {!unlocked ? <Lock className="absolute right-1.5 top-1.5 size-3 text-muted/60" /> : null}
            </motion.button>
          );
        })}
      </div>
      <p className="mt-2.5 text-center text-xs text-muted">
        {locked
          ? "Locked in"
          : `${isProgressive ? "Stage" : "Level"} ${state.levelIndex + 1} · ${formatLength(engine.clipLengthMs)} clip · ${pointsFor(state.levelIndex)} pts if correct${
              isProgressive && state.levelIndex < engine.levels.length - 1 ? " · more soon" : ""
            }`}
      </p>
    </div>
  );
}

export function OptionTile(props: { index: number; label: string; status: OptionStatus; points: number | null; disabled: boolean; onClick: () => void }) {
  const { index, label, status, points, disabled, onClick } = props;
  const tone = {
    default: "border-line bg-surface text-fg",
    selected: "border-primary bg-surface text-fg",
    correct: "border-success bg-[color-mix(in_srgb,var(--success)_14%,var(--surface))] text-fg",
    wrong: "border-danger bg-[color-mix(in_srgb,var(--danger)_12%,var(--surface))] text-fg",
  }[status];

  return (
    <motion.button
      initial={{ opacity: 0, x: 10 }}
      animate={status === "wrong" ? { opacity: 1, x: [0, -6, 6, -4, 4, 0] } : { opacity: 1, x: 0 }}
      transition={status === "wrong" ? { duration: 0.4 } : { delay: index * 0.06, duration: 0.3, ease: [0.22, 1, 0.36, 1] }}
      whileHover={disabled ? undefined : { x: 3 }}
      whileTap={disabled ? undefined : { scale: 0.99 }}
      disabled={disabled}
      onClick={onClick}
      className={clsx("relative flex w-full items-center gap-3 rounded-2xl border px-4 py-3.5 text-left transition-colors", tone, !disabled && "hover:bg-surface-2")}
    >
      <span className="grid size-7 shrink-0 place-items-center rounded-lg bg-surface-2 text-xs font-semibold text-muted">
        {status === "correct" ? <Check className="size-4 text-success" /> : status === "wrong" ? <X className="size-4 text-danger" /> : index + 1}
      </span>
      <span className="flex-1 text-sm font-medium">{label}</span>
      <AnimatePresence>
        {points !== null ? (
          <motion.span
            initial={{ opacity: 0, y: 6, scale: 0.9 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            className="rounded-full bg-success px-2.5 py-0.5 text-xs font-semibold text-primary-fg"
          >
            +{points}
          </motion.span>
        ) : null}
      </AnimatePresence>
    </motion.button>
  );
}
