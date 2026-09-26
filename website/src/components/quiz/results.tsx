"use client";

import { Flame, Target, Trophy } from "lucide-react";
import { motion } from "motion/react";
import { useRouter } from "next/navigation";
import { Button } from "@/components/ui/button";
import { Stagger, StaggerItem } from "@/components/ui/card";
import { AnimatedNumber } from "@/components/ui/misc";
import { formatPercent, GAME_MODES } from "@/lib/meta";
import type { QuizState } from "@/lib/quiz-engine";
import type { Quiz } from "@/lib/types";

// Mirrors the app's current results view (score, accuracy, correct, best
// streak). The richer per-song breakdown is Phase 13, built for both later.
export function QuizResults({ quiz, state }: { quiz: Quiz; state: QuizState }) {
  const router = useRouter();
  const session = state.session!;
  const answered = session.correct_answers + session.wrong_answers;
  const accuracy = answered === 0 ? 0 : session.correct_answers / answered;
  const mode = GAME_MODES[quiz.game_mode];

  const title = state.gameOver
    ? quiz.game_mode === "streak"
      ? `Streak over — ${session.correct_answers} in a row!`
      : "Out of lives!"
    : "Quiz complete!";

  const stats = [
    { icon: Target, label: "Accuracy", value: formatPercent(accuracy) },
    { icon: Trophy, label: "Correct", value: `${session.correct_answers}/${answered}` },
    { icon: Flame, label: "Best streak", value: String(session.best_streak) },
  ];

  return (
    <div className="flex flex-col items-center pt-6 text-center">
      <motion.span
        initial={{ scale: 0.6, opacity: 0 }}
        animate={{ scale: 1, opacity: 1 }}
        transition={{ type: "spring", stiffness: 260, damping: 18 }}
        className="grid size-16 place-items-center rounded-2xl"
        style={{ background: `color-mix(in srgb, ${mode.color} 18%, transparent)`, color: mode.color }}
      >
        <mode.icon className="size-7" />
      </motion.span>
      <motion.h1 initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 0.1 }} className="mt-5 font-display text-3xl text-fg">
        {title}
      </motion.h1>
      <p className="mt-1 text-sm text-muted">{mode.name}</p>

      <motion.div initial={{ opacity: 0, scale: 0.95 }} animate={{ opacity: 1, scale: 1 }} transition={{ delay: 0.2 }} className="mt-8">
        <p className="text-xs uppercase tracking-[0.2em] text-muted">Final score</p>
        <AnimatedNumber value={session.score} className="font-display text-6xl text-primary" />
      </motion.div>

      <Stagger className="mt-10 grid w-full grid-cols-3 gap-3" delay={0.35}>
        {stats.map(({ icon: Icon, label, value }) => (
          <StaggerItem key={label} className="rounded-2xl border border-line bg-surface p-4 shadow-soft">
            <Icon className="mx-auto size-5 text-muted" />
            <p className="mt-2 text-xl font-semibold tabular-nums text-fg">{value}</p>
            <p className="text-xs text-muted">{label}</p>
          </StaggerItem>
        ))}
      </Stagger>

      <motion.div initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ delay: 0.6 }} className="mt-10 flex w-full flex-col gap-3 sm:flex-row">
        {quiz.source_type === "daily" ? (
          <Button full onClick={() => router.push("/daily")}>
            Today&apos;s leaderboard
          </Button>
        ) : (
          <Button full onClick={() => router.push("/play")}>
            New quiz
          </Button>
        )}
        <Button full variant="secondary" onClick={() => router.push("/")}>
          Back to home
        </Button>
      </motion.div>
    </div>
  );
}
