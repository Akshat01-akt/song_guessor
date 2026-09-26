"use client";

import { useQueryClient } from "@tanstack/react-query";
import clsx from "clsx";
import { CalendarDays, Clock, Flame, Gauge, Hourglass, ListMusic, Play, Repeat1, Trophy, Users } from "lucide-react";
import { motion } from "motion/react";
import { useEffect, useState } from "react";
import { LeaderboardRow } from "@/components/leaderboard-row";
import { Card, Stagger, StaggerItem } from "@/components/ui/card";
import { Equalizer } from "@/components/ui/dialog";
import { AnimatedNumber, ErrorState, SectionLabel, Skeleton } from "@/components/ui/misc";
import { errorText } from "@/lib/api";
import { dailyApi } from "@/lib/endpoints";
import { formatNumber } from "@/lib/meta";
import { useDaily, useDailyLeaderboard, useLaunchQuiz } from "@/lib/queries";
import type { DailyChallenge } from "@/lib/types";
import { useAuth } from "@/providers/auth-provider";

// Streak bonus is 25 × min(streak, 10) — GAMEPLAY_MECHANICS.md §7.
const BONUS_STEP = 25;
const BONUS_CAP = 10;

export default function DailyPage() {
  const { user } = useAuth();
  const daily = useDaily();
  const board = useDailyLeaderboard();
  const { launch, busy, overlay } = useLaunchQuiz();

  // Fetching the quiz doesn't use the attempt; starting the session does,
  // and the quiz page's "Ready?" dialog warns about that first (as the app).
  const play = () => launch(dailyApi.quiz, "Loading today's challenge…");

  if (daily.isPending) {
    return (
      <div className="grid gap-4 lg:grid-cols-2">
        <Skeleton className="h-56" />
        <Skeleton className="h-56" />
      </div>
    );
  }
  if (daily.isError) return <ErrorState message={errorText(daily.error)} onRetry={() => daily.refetch()} />;

  const d = daily.data;
  return (
    <>
      {overlay}
      <div className="grid gap-x-8 lg:grid-cols-[minmax(0,1.1fr)_minmax(0,1fr)]">
        <div className="flex min-w-0 flex-col gap-4">
          <ChallengeHeader daily={d} />
          <StreakCard daily={d} />
          <motion.div initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.15 }}>
            {d.status === "available" ? (
              <motion.button
                onClick={play}
                disabled={busy}
                whileHover={{ y: -2 }}
                whileTap={{ scale: 0.99 }}
                className="group flex w-full items-center justify-between gap-4 rounded-2xl bg-primary p-5 text-left text-primary-fg shadow-soft disabled:opacity-70"
              >
                <span>
                  <span className="block font-display text-2xl">Play today&apos;s challenge</span>
                  <span className="block text-sm opacity-80">
                    {d.question_count} songs · you get one go
                  </span>
                </span>
                <span className="grid size-12 shrink-0 place-items-center rounded-full bg-primary-fg text-primary transition-transform group-hover:scale-105">
                  <Play className="ml-0.5 size-5 fill-current" />
                </span>
              </motion.button>
            ) : d.status === "in_progress" ? (
              <Card className="flex items-start gap-3 text-sm text-muted">
                <Hourglass className="mt-0.5 size-5 shrink-0" />
                You started today&apos;s challenge but didn&apos;t finish it, so today&apos;s attempt is used. A new challenge starts at the reset.
              </Card>
            ) : (
              <ResultCard daily={d} />
            )}
          </motion.div>
        </div>

        {/* SectionLabel's top margin would push this column below the header on wide screens. */}
        <div className="min-w-0 lg:-mt-10">
          <SectionLabel>Today&apos;s leaderboard</SectionLabel>
          {board.isPending ? (
            <div className="flex flex-col gap-2">
              {[0, 1, 2].map((i) => (
                <Skeleton key={i} className="h-14" />
              ))}
            </div>
          ) : board.isError ? (
            <ErrorState message={errorText(board.error)} onRetry={() => board.refetch()} />
          ) : board.data.entries.length === 0 ? (
            <Card className="flex flex-col items-center gap-3 py-10 text-center text-sm text-muted">
              <Trophy className="size-7" />
              Nobody has finished today&apos;s challenge yet — be the first.
            </Card>
          ) : (
            <Stagger className="flex flex-col gap-2" delay={0.2}>
              {board.data.entries.map((entry) => (
                <StaggerItem key={entry.user_id}>
                  <LeaderboardRow entry={entry} isMe={entry.user_id === user?.id} />
                </StaggerItem>
              ))}
            </Stagger>
          )}
        </div>
      </div>
    </>
  );
}

/** "3h 12m 05s" until the reset; refetches today's challenge once it passes. */
function useCountdown(resetsAt: string) {
  const queryClient = useQueryClient();
  const [now, setNow] = useState(() => Date.now());
  const left = new Date(resetsAt).getTime() - now;
  const expired = left <= 0;

  useEffect(() => {
    const id = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(id);
  }, []);

  useEffect(() => {
    if (expired) queryClient.invalidateQueries({ queryKey: ["daily"] });
  }, [expired, queryClient]);

  if (expired) return "New challenge loading…";
  const s = Math.floor(left / 1000);
  const pad = (n: number) => String(n).padStart(2, "0");
  return `${Math.floor(s / 3600)}h ${pad(Math.floor(s / 60) % 60)}m ${pad(s % 60)}s`;
}

function ChallengeHeader({ daily }: { daily: DailyChallenge }) {
  const countdown = useCountdown(daily.resets_at);
  // challenge_date is a UTC calendar day ("2026-09-26") — format it as such.
  const date = new Date(`${daily.challenge_date}T00:00:00Z`).toLocaleDateString("en-US", {
    weekday: "long",
    month: "short",
    day: "numeric",
    timeZone: "UTC",
  });
  const facts = [
    { icon: ListMusic, label: `${daily.question_count} songs` },
    { icon: Gauge, label: daily.difficulty[0].toUpperCase() + daily.difficulty.slice(1) },
    { icon: Users, label: `${formatNumber(daily.total_players)} played` },
    { icon: Repeat1, label: "One attempt" },
  ];

  return (
    <motion.header
      initial={{ opacity: 0, y: 10 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
      className="relative overflow-hidden rounded-3xl border border-[#c2a261]/35 bg-[linear-gradient(135deg,color-mix(in_srgb,#c2a261_22%,var(--surface)),color-mix(in_srgb,var(--accent)_10%,var(--surface)))] p-6 shadow-soft sm:p-7"
    >
      <CalendarDays aria-hidden className="pointer-events-none absolute -right-6 -top-6 size-36 text-[#c2a261] opacity-10" />
      <p className="flex items-center gap-2 text-xs font-semibold uppercase tracking-[0.14em] text-muted">
        <Equalizer playing bars={4} color="#c2a261" /> Daily Challenge
      </p>
      <h1 className="mt-3 font-display text-3xl tracking-tight text-fg sm:text-4xl">{date}</h1>
      <p className="mt-1.5 flex items-center gap-1.5 text-sm text-muted">
        <Clock className="size-4" />
        New challenge in <span className="font-medium tabular-nums text-fg">{countdown}</span>
      </p>
      <div className="mt-5 flex flex-wrap gap-2">
        {facts.map(({ icon: Icon, label }) => (
          <span key={label} className="inline-flex items-center gap-1.5 rounded-full bg-surface/70 px-3 py-1 text-xs font-medium text-fg">
            <Icon className="size-3.5 text-muted" />
            {label}
          </span>
        ))}
      </div>
    </motion.header>
  );
}

/** Streak message plus a 10-step meter — the bonus grows until the cap. */
function StreakCard({ daily }: { daily: DailyChallenge }) {
  const streak = daily.daily_streak;
  const bonus = `+${daily.streak_bonus}`;
  const message =
    daily.status === "completed"
      ? `${streak}-day streak — ${bonus} bonus included in your score`
      : daily.status === "in_progress"
        ? streak > 0
          ? `Your ${streak}-day streak resets tomorrow`
          : "Finish a challenge to start a streak"
        : streak > 0
          ? `${streak}-day streak — play today for a ${bonus} bonus`
          : `Play today to start a streak (${bonus} bonus)`;
  const filled = Math.min(streak, BONUS_CAP);

  return (
    <motion.div
      initial={{ opacity: 0, y: 10 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.4, delay: 0.08 }}
      className="rounded-2xl border border-[#c27f64]/30 bg-[#c27f64]/10 p-4"
    >
      <p className="flex items-center gap-2 text-sm font-medium text-[#c27f64]">
        <motion.span animate={streak > 0 ? { scale: [1, 1.15, 1] } : undefined} transition={{ duration: 1.4, repeat: Infinity }}>
          <Flame className={clsx("size-5", streak > 0 && "fill-[#c27f64]/30")} />
        </motion.span>
        {message}
      </p>
      <div className="mt-3 flex gap-1" aria-label={`Streak bonus ${filled} of ${BONUS_CAP}`}>
        {Array.from({ length: BONUS_CAP }, (_, i) => (
          <motion.span
            key={i}
            initial={{ scaleY: 0.3, opacity: 0 }}
            animate={{ scaleY: 1, opacity: 1 }}
            transition={{ delay: 0.2 + i * 0.04 }}
            className={clsx("h-2 flex-1 rounded-full", i < filled ? "bg-[#c27f64]" : "bg-[#c27f64]/15")}
          />
        ))}
      </div>
      <p className="mt-1.5 text-xs text-muted">
        {filled >= BONUS_CAP ? `Max bonus reached: +${BONUS_STEP * BONUS_CAP} a day` : `Bonus grows +${BONUS_STEP} a day, up to +${BONUS_STEP * BONUS_CAP}`}
      </p>
    </motion.div>
  );
}

function ResultCard({ daily }: { daily: DailyChallenge }) {
  return (
    <Card className="flex items-center justify-between gap-4">
      <div>
        <p className="text-xs text-muted">Today&apos;s score</p>
        <AnimatedNumber value={daily.my_score ?? 0} className="font-display text-4xl font-semibold text-accent" />
      </div>
      <div className="text-right">
        <p className="font-display text-3xl font-semibold text-fg">{daily.my_rank === null ? "—" : `#${daily.my_rank}`}</p>
        <p className="text-xs text-muted">of {formatNumber(daily.total_players)} today</p>
      </div>
    </Card>
  );
}
