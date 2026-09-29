"use client";

import clsx from "clsx";
import { Globe, RefreshCw, Trophy, Users } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useState } from "react";
import { LeaderboardRow } from "@/components/leaderboard-row";
import { Podium } from "@/components/podium";
import { Card } from "@/components/ui/card";
import { AnimatedNumber, ErrorState, PageHeader, Segmented, Skeleton, TierBadge } from "@/components/ui/misc";
import { Watermark } from "@/components/ui/watermark";
import { errorText } from "@/lib/api";
import { formatNumber, GAME_MODE_ORDER, GAME_MODES, LIVE_MODES, topPercent } from "@/lib/meta";
import { useLeaderboard } from "@/lib/queries";
import type { Leaderboard, LeaderboardMode, LeaderboardPeriod } from "@/lib/types";
import { useAuth } from "@/providers/auth-provider";

const PERIODS: { value: LeaderboardPeriod; label: string }[] = [
  { value: "all_time", label: "All time" },
  { value: "monthly", label: "Monthly" },
  { value: "weekly", label: "Weekly" },
];

// Same filter row as the app: all modes, live games, then each game mode.
const MODE_CHIPS = [
  { value: "all" as LeaderboardMode, label: "All modes", icon: Globe, color: "var(--primary)" },
  { value: "multiplayer" as LeaderboardMode, label: "Multiplayer", icon: Users, color: LIVE_MODES.room.color },
  ...GAME_MODE_ORDER.map((m) => ({ value: m as LeaderboardMode, label: GAME_MODES[m].name, icon: GAME_MODES[m].icon, color: GAME_MODES[m].color })),
];

export default function LeaderboardPage() {
  const { user } = useAuth();
  const [period, setPeriod] = useState<LeaderboardPeriod>("all_time");
  const [mode, setMode] = useState<LeaderboardMode>("all");
  const board = useLeaderboard(period, mode);

  return (
    <>
      <PageHeader title="Leaderboard" subtitle="Shared with the app — every quiz you finish counts." />

      <div className="flex flex-col gap-3">
        <div className="flex items-center justify-between gap-3">
          <Segmented options={PERIODS} value={period} onChange={setPeriod} layoutId="lb-period" />
          <button
            onClick={() => board.refetch()}
            aria-label="Refresh leaderboard"
            className="grid size-10 shrink-0 place-items-center rounded-xl border border-line bg-surface text-muted transition-colors hover:text-fg"
          >
            <RefreshCw className={clsx("size-4", board.isFetching && "animate-spin")} />
          </button>
        </div>
        {/* Scrolls sideways on phones, wraps on wider screens. */}
        <div className="-mx-4 flex gap-2 overflow-x-auto px-4 pb-1 [scrollbar-width:none] md:mx-0 md:flex-wrap md:px-0">
          {MODE_CHIPS.map(({ value, label, icon: Icon, color }) => {
            const selected = value === mode;
            return (
              <motion.button
                key={value}
                onClick={() => setMode(value)}
                whileTap={{ scale: 0.95 }}
                className={clsx(
                  "inline-flex shrink-0 items-center gap-1.5 rounded-full border px-3.5 py-1.5 text-sm transition-colors",
                  selected ? "font-medium text-[#1e1f22]" : "border-line bg-surface text-fg hover:bg-surface-2",
                )}
                style={selected ? { background: color, borderColor: color } : undefined}
              >
                <Icon className="size-4" style={selected ? undefined : { color }} />
                {label}
              </motion.button>
            );
          })}
        </div>
      </div>

      <div className="mt-8 grid gap-6 lg:grid-cols-[minmax(0,1fr)_300px]">
        <div className={clsx("min-w-0 transition-opacity", board.isPlaceholderData && "opacity-60")}>
          {board.isPending ? (
            <BoardSkeleton />
          ) : board.isError ? (
            <ErrorState message={errorText(board.error)} onRetry={() => board.refetch()} />
          ) : board.data.entries.length === 0 ? (
            <Card className="flex flex-col items-center gap-3 py-12 text-center">
              <Trophy className="size-8 text-muted" />
              <p className="max-w-xs text-sm text-muted">No scores on this board yet — finish a quiz to claim the top spot.</p>
            </Card>
          ) : (
            <Board key={`${board.data.period}-${board.data.mode}`} board={board.data} myId={user?.id} />
          )}
        </div>

        {board.data ? <MyStanding board={board.data} /> : null}
      </div>
    </>
  );
}

function BoardSkeleton() {
  return (
    <div className="flex flex-col gap-2">
      <Skeleton className="mb-3 h-56" />
      {[0, 1, 2, 3, 4].map((i) => (
        <Skeleton key={i} className="h-16" />
      ))}
    </div>
  );
}

function Board({ board, myId }: { board: Leaderboard; myId?: string }) {
  const rest = board.entries.slice(3);
  return (
    <>
      <Podium entries={board.entries.slice(0, 3)} myId={myId} />
      <ol className="mt-4 flex flex-col gap-2">
        <AnimatePresence initial>
          {rest.map((entry, i) => (
            <motion.li
              key={entry.user_id}
              layout
              initial={{ opacity: 0, x: 16 }}
              animate={{ opacity: 1, x: 0 }}
              transition={{ duration: 0.3, delay: Math.min(i, 12) * 0.03, ease: [0.22, 1, 0.36, 1] }}
            >
              <LeaderboardRow entry={entry} isMe={entry.user_id === myId} />
            </motion.li>
          ))}
        </AnimatePresence>
      </ol>
      <p className="mt-5 text-center text-xs text-muted">
        {formatNumber(board.total_players)} {board.total_players === 1 ? "player" : "players"} on this board
      </p>
    </>
  );
}

/**
 * The player's own place on the selected board. Sticks above the tab bar on
 * phones; sits in the side column on wide screens.
 */
function MyStanding({ board }: { board: Leaderboard }) {
  const rank = board.my_rank;
  const players = `${formatNumber(board.total_players)} ${board.total_players === 1 ? "player" : "players"}`;
  return (
    <aside className="sticky bottom-24 z-10 md:bottom-6 lg:bottom-auto lg:top-12 lg:self-start">
      <motion.div
        initial={{ opacity: 0, y: 12 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.4, delay: 0.2 }}
        className="sweep flex items-center gap-3 rounded-2xl border border-primary/30 bg-surface/95 p-3 shadow-soft backdrop-blur lg:flex-col lg:items-stretch lg:gap-4 lg:p-5"
        style={{ "--sweep": "var(--primary)" } as React.CSSProperties}
      >
        <Watermark icon={Trophy} color="var(--primary)" className="-bottom-6 -right-4 hidden size-28 lg:block" />
        <div className="flex items-center gap-3">
          <span className="rounded-xl bg-primary/15 px-2.5 py-1.5 font-display text-xl font-semibold text-primary lg:text-3xl">
            {rank === null ? "—" : `#${rank}`}
          </span>
          <span className="min-w-0">
            <span className="block text-sm font-medium text-fg">Your rank</span>
            <span className="block truncate text-xs text-muted">
              {rank === null
                ? "Play a quiz to get ranked here"
                : // Only brag about the percentile in the top half, like the app.
                  `${rank * 2 <= board.total_players ? `Top ${topPercent(rank, board.total_players)} · ` : ""}of ${players}`}
            </span>
          </span>
        </div>
        <div className="ml-auto flex items-center gap-3 lg:ml-0 lg:justify-between lg:border-t lg:border-line lg:pt-4">
          <TierBadge tier={board.my_tier} />
          <span className="font-display text-xl font-semibold text-accent">
            <AnimatedNumber value={board.my_points} />
            <span className="ml-1 hidden font-sans text-xs font-normal text-muted lg:inline">pts</span>
          </span>
        </div>
      </motion.div>
    </aside>
  );
}
