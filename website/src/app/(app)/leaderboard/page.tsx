"use client";

import clsx from "clsx";
import { Crown, Globe, RefreshCw, Trophy, UserRound } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useState } from "react";
import { LeaderboardRow } from "@/components/leaderboard-row";
import { Card } from "@/components/ui/card";
import { AnimatedNumber, Avatar, ErrorState, PageHeader, Segmented, Skeleton, TierBadge } from "@/components/ui/misc";
import { Watermark } from "@/components/ui/watermark";
import { errorText } from "@/lib/api";
import { formatNumber, GAME_MODE_ORDER, GAME_MODES, topPercent } from "@/lib/meta";
import { useLeaderboard } from "@/lib/queries";
import type { Leaderboard, LeaderboardEntry, LeaderboardMode, LeaderboardPeriod } from "@/lib/types";
import { useAuth } from "@/providers/auth-provider";

const PERIODS: { value: LeaderboardPeriod; label: string }[] = [
  { value: "all_time", label: "All time" },
  { value: "monthly", label: "Monthly" },
  { value: "weekly", label: "Weekly" },
];

// Same filter row as the app: all modes, then each game mode.
const MODE_CHIPS = [
  { value: "all" as LeaderboardMode, label: "All modes", icon: Globe, color: "var(--primary)" },
  ...GAME_MODE_ORDER.map((m) => ({ value: m as LeaderboardMode, label: GAME_MODES[m].name, icon: GAME_MODES[m].icon, color: GAME_MODES[m].color })),
];

const MEDALS = ["#c2a261", "#9ea5ab", "#b08868"];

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

/** 2nd · 1st · 3rd with the winner raised; empty places keep #1 centred. */
function Podium({ entries, myId }: { entries: LeaderboardEntry[]; myId?: string }) {
  const heights = ["h-28 sm:h-32", "h-20 sm:h-24", "h-14 sm:h-[4.5rem]"];
  return (
    <Card className="relative overflow-hidden px-3 pb-0 pt-6 sm:px-6">
      <div className="pointer-events-none absolute inset-x-0 -top-24 mx-auto h-48 w-2/3 rounded-full bg-[#c2a261]/15 blur-3xl" />
      {/* two stage lights sweeping over the podium */}
      <span aria-hidden className="stage-beam left-[18%]" />
      <span aria-hidden className="stage-beam right-[18%]" style={{ animationDelay: "-3s", animationDirection: "reverse" }} />
      <div className="relative grid grid-cols-3 items-end gap-2 sm:gap-4">
        {[1, 0, 2].map((i) => {
          const entry = entries[i];
          const color = MEDALS[i];
          const first = i === 0;
          const isMe = entry?.user_id === myId;
          return (
            <motion.div
              key={i}
              initial={{ opacity: 0, y: 20 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.5, delay: first ? 0.25 : 0.1 + i * 0.08, ease: [0.22, 1, 0.36, 1] }}
              className="flex min-w-0 flex-col items-center"
            >
              {first ? (
                <motion.span
                  className="relative"
                  animate={{ y: [0, -4, 0], rotate: [-4, 4, -4] }}
                  transition={{ duration: 3, repeat: Infinity, ease: "easeInOut" }}
                >
                  <Crown className="mb-1 size-7" style={{ color }} />
                  {[
                    { top: "-6px", left: "-14px", d: "0s" },
                    { top: "4px", left: "30px", d: "0.8s" },
                    { top: "-14px", left: "14px", d: "1.6s" },
                  ].map((p, k) => (
                    <span key={k} aria-hidden className="wm-sparkle" style={{ top: p.top, left: p.left, animationDelay: p.d, color }} />
                  ))}
                </motion.span>
              ) : null}
              {entry ? (
                <>
                  <Avatar username={entry.username} size={first ? 64 : 50} ring={color} />
                  <span className={clsx("mt-2 w-full truncate text-center text-sm font-medium", isMe ? "text-primary" : "text-fg")}>
                    {isMe ? "You" : entry.username}
                  </span>
                  <span className="mt-1">
                    <TierBadge tier={entry.tier} compact />
                  </span>
                </>
              ) : (
                <>
                  <span
                    className="grid place-items-center rounded-full border-2 border-dashed border-line text-muted"
                    style={{ width: first ? 64 : 50, height: first ? 64 : 50 }}
                  >
                    <UserRound className="size-5" />
                  </span>
                  <span className="mt-2 text-sm text-muted">Open spot</span>
                  <span className="mt-1 h-[22px]" />
                </>
              )}
              <div
                className={clsx("grow-up mt-3 flex w-full flex-col items-center rounded-t-xl pt-2", heights[i])}
                style={{
                  background: `linear-gradient(to bottom, color-mix(in srgb, ${color} 45%, transparent), color-mix(in srgb, ${color} 6%, transparent))`,
                  animationDelay: `${first ? 250 : 100 + i * 80}ms`,
                }}
              >
                <span className="font-display text-xl font-semibold text-fg">#{i + 1}</span>
                {entry ? <span className="text-xs font-semibold tabular-nums text-fg/80">{formatNumber(entry.points)}</span> : null}
              </div>
            </motion.div>
          );
        })}
      </div>
    </Card>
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
