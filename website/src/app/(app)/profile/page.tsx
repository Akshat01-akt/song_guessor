"use client";

import clsx from "clsx";
import {
  CalendarDays,
  CircleCheck,
  Flame,
  Gamepad2,
  LibraryBig,
  LogOut,
  Monitor,
  Moon,
  Star,
  Sun,
  Swords,
  Target,
  type LucideIcon,
} from "lucide-react";
import { motion } from "motion/react";
import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card, IconTile, Stagger, StaggerItem } from "@/components/ui/card";
import { SonarNotes, useTilt, VinylStage } from "@/components/quick-play-hero";
import { Dialog, Equalizer } from "@/components/ui/dialog";
import { AnimatedNumber, Avatar, ErrorState, SectionLabel, Segmented, Skeleton } from "@/components/ui/misc";
import { Watermark } from "@/components/ui/watermark";
import { errorText } from "@/lib/api";
import { formatNumber, formatPercent, GAME_MODES, LIVE_MODES, modeLabel, modeMeta, ordinal, SOURCES, TIERS, timeAgo } from "@/lib/meta";
import { useHistory, useStats } from "@/lib/queries";
import type { MultiplayerStats, QuizHistoryItem, User, UserStats } from "@/lib/types";
import { useAuth } from "@/providers/auth-provider";
import { useTheme, type ThemeChoice } from "@/providers/theme-provider";

// Card look with tighter padding (Card's own p-5 can't be overridden reliably).
const ROW = "rounded-2xl border border-line bg-surface p-3 shadow-soft sm:p-4";

const THEMES: { value: ThemeChoice; label: string }[] = [
  { value: "system", label: "System" },
  { value: "light", label: "Light" },
  { value: "dark", label: "Dark" },
];

export default function ProfilePage() {
  const { user, signOut } = useAuth();
  const { theme, setTheme } = useTheme();
  const stats = useStats();
  const history = useHistory();
  const [confirmLogout, setConfirmLogout] = useState(false);

  if (!user) return null;

  return (
    <>
      <ProfileHeader user={user} />

      <div className="grid gap-x-8 lg:grid-cols-[minmax(0,1.15fr)_minmax(0,1fr)]">
        <div className="min-w-0">
          <SectionLabel>Rank</SectionLabel>
          {stats.isPending ? (
            <Skeleton className="h-40" />
          ) : stats.isError ? (
            <ErrorState message={errorText(stats.error)} onRetry={() => stats.refetch()} />
          ) : (
            <RankCard stats={stats.data} />
          )}

          <SectionLabel>Your stats</SectionLabel>
          {stats.isPending ? (
            <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
              {[0, 1, 2, 3, 4, 5].map((i) => (
                <Skeleton key={i} className="h-20" />
              ))}
            </div>
          ) : stats.data ? (
            <StatsGrid stats={stats.data} />
          ) : null}

          {stats.data && stats.data.modes.length > 0 ? (
            <>
              <SectionLabel>Points by mode</SectionLabel>
              <ModeBreakdown stats={stats.data} />
            </>
          ) : null}

          {stats.data ? (
            <>
              <SectionLabel>Multiplayer</SectionLabel>
              <MultiplayerCard stats={stats.data.multiplayer} />
            </>
          ) : null}
        </div>

        <div className="min-w-0">
          <SectionLabel>Recent quizzes</SectionLabel>
          {history.isPending ? (
            <div className="flex flex-col gap-2">
              {[0, 1, 2].map((i) => (
                <Skeleton key={i} className="h-[72px]" />
              ))}
            </div>
          ) : history.isError ? (
            <ErrorState message={errorText(history.error)} onRetry={() => history.refetch()} />
          ) : history.data.length === 0 ? (
            <Card className="flex items-center gap-3 text-sm text-muted">
              <LibraryBig className="size-5 shrink-0" />
              No quizzes yet — finish one and it shows up here.
            </Card>
          ) : (
            <Stagger className="flex flex-col gap-2" delay={0.15}>
              {history.data.map((item) => (
                <StaggerItem key={item.session_id}>
                  <HistoryRow item={item} />
                </StaggerItem>
              ))}
            </Stagger>
          )}

          <SectionLabel>Settings</SectionLabel>
          <Card className="flex flex-col gap-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <span className="flex items-center gap-2 text-sm font-medium text-fg">
                {theme === "dark" ? <Moon className="size-4" /> : theme === "light" ? <Sun className="size-4" /> : <Monitor className="size-4" />}
                Appearance
              </span>
              <Segmented options={THEMES} value={theme} onChange={setTheme} layoutId="theme-choice" />
            </div>
            <Button variant="danger" full onClick={() => setConfirmLogout(true)}>
              <LogOut className="size-4" /> Log out
            </Button>
          </Card>
        </div>
      </div>

      <Dialog
        open={confirmLogout}
        title="Log out?"
        message="You'll need to log in again to play."
        icon={<LogOut className="size-5" />}
        accent="var(--danger)"
        confirmLabel="Log out"
        onConfirm={() => signOut()}
        onCancel={() => setConfirmLogout(false)}
      />
    </>
  );
}

/**
 * Name card styled like Home's Quick Play: record player stage, a light
 * sweep, and notes rising out of the avatar's sonar rings. Tilts with the mouse.
 */
function ProfileHeader({ user }: { user: User }) {
  const joined = new Date(user.created_at).toLocaleDateString("en-US", { month: "short", year: "numeric" });
  const tilt = useTilt();
  return (
    <div className="[perspective:1200px]">
      <motion.header
        {...tilt}
        initial={{ opacity: 0, y: 10 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
        className="hero-anim group relative isolate flex items-center gap-5 overflow-hidden rounded-3xl bg-[linear-gradient(135deg,#8a6f9a,#5e7d6a)] p-6 text-white shadow-soft sm:gap-7 sm:p-8 sm:pr-56"
      >
        <VinylStage blob="bg-[#d3a284]/40" strip="bg-white" />
        <motion.span
          initial={{ scale: 0.6, opacity: 0 }}
          animate={{ scale: 1, opacity: 1 }}
          transition={{ type: "spring", stiffness: 260, damping: 18, delay: 0.1 }}
        >
          <SonarNotes color="border-white/60" noteColor="text-white">
            <span className="sm:hidden">
              <Avatar username={user.username} size={60} />
            </span>
            <span className="hidden sm:block">
              <Avatar username={user.username} size={84} />
            </span>
          </SonarNotes>
        </motion.span>
        <div className="relative min-w-0">
          <span className="inline-flex items-center gap-2 rounded-full bg-white/15 px-3 py-1 text-xs font-medium backdrop-blur-sm">
            <Equalizer playing bars={3} color="currentColor" /> Now playing
          </span>
          <h1 className="mt-2 truncate font-display text-2xl tracking-tight sm:text-4xl">{user.username}</h1>
          <p className="truncate text-sm text-white/80">{user.email}</p>
          <p className="mt-1 text-xs text-white/70">Member since {joined}</p>
        </div>
      </motion.header>
    </div>
  );
}

/** Tier, global rank, this week's points and progress to the next tier. */
function RankCard({ stats }: { stats: UserStats }) {
  const { tier } = stats;
  const meta = TIERS[tier.name] ?? TIERS.bronze;
  const TierIcon = meta.icon;
  const next = tier.next_min_points;
  const progress = next === null ? 1 : Math.min(1, Math.max(0, (stats.total_score - tier.min_points) / (next - tier.min_points)));
  const nextLabel = tier.next_name ? (TIERS[tier.next_name]?.label ?? tier.next_name) : null;

  return (
    <motion.div
      initial={{ opacity: 0, y: 10 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.4, delay: 0.05 }}
      className="sweep rounded-3xl border p-5 shadow-soft sm:p-6"
      style={
        {
          background: `color-mix(in srgb, ${meta.color} 10%, var(--surface))`,
          borderColor: `color-mix(in srgb, ${meta.color} 35%, transparent)`,
          "--sweep": meta.color,
        } as React.CSSProperties
      }
    >
      <Watermark icon={TierIcon} color={meta.color} className="-bottom-14 -right-10 size-40" />
      <div className="flex items-center gap-4">
        <span className="relative grid size-14 shrink-0 place-items-center rounded-full" style={{ background: `color-mix(in srgb, ${meta.color} 20%, transparent)` }}>
          {/* soft pulse around the tier icon */}
          <motion.span
            className="absolute inset-0 rounded-full"
            style={{ border: `2px solid ${meta.color}` }}
            animate={{ scale: [1, 1.35], opacity: [0.5, 0] }}
            transition={{ duration: 2.2, repeat: Infinity, ease: "easeOut" }}
          />
          <TierIcon className="size-7" style={{ color: meta.color }} />
        </span>
        <div className="min-w-0 flex-1">
          <p className="font-display text-xl font-semibold sm:text-2xl" style={{ color: meta.color }}>
            {meta.label} tier
          </p>
          <p className="text-xs text-muted">
            <AnimatedNumber value={stats.total_score} /> points earned
          </p>
        </div>
        <div className="text-right">
          <p className="font-display text-xl font-semibold text-fg sm:text-2xl">{stats.global_rank === null ? "—" : `#${formatNumber(stats.global_rank)}`}</p>
          <p className="text-xs text-muted">Global</p>
        </div>
      </div>

      <div className="mt-5 h-2 overflow-hidden rounded-full" style={{ background: `color-mix(in srgb, ${meta.color} 15%, transparent)` }}>
        <motion.div
          className="h-full rounded-full"
          style={{ background: meta.color }}
          initial={{ width: 0 }}
          animate={{ width: `${progress * 100}%` }}
          transition={{ duration: 1, delay: 0.25, ease: [0.22, 1, 0.36, 1] }}
        />
      </div>
      <div className="mt-2 flex flex-wrap justify-between gap-x-4 gap-y-1 text-xs">
        <span className="text-muted">{next === null ? "Top tier reached" : `${formatNumber(next - stats.total_score)} to ${nextLabel}`}</span>
        <span className="font-semibold text-primary">+{formatNumber(stats.weekly_points)} this week</span>
      </div>
    </motion.div>
  );
}

function StatsGrid({ stats }: { stats: UserStats }) {
  const tiles: { icon: LucideIcon; color: string; label: string; value: number; suffix?: string }[] = [
    { icon: Gamepad2, color: "#7e93ad", label: "Games played", value: stats.games_played },
    { icon: Star, color: "#c2a261", label: "Total score", value: stats.total_score },
    { icon: Target, color: "#7d9a86", label: "Accuracy", value: Math.round(stats.accuracy * 100), suffix: "%" },
    { icon: CircleCheck, color: "#5e8a6a", label: "Correct answers", value: stats.correct_answers },
    { icon: Flame, color: "#c27f64", label: "Best streak", value: stats.best_streak },
    { icon: CalendarDays, color: "#a38bad", label: "Day streak", value: stats.day_streak },
  ];
  return (
    <Stagger className="grid grid-cols-2 gap-3 sm:grid-cols-3" delay={0.1}>
      {tiles.map(({ icon: Icon, color, label, value, suffix }) => (
        <StaggerItem
          key={label}
          whileHover={{ y: -2 }}
          className="relative isolate flex items-center gap-3 overflow-hidden rounded-2xl border p-3 sm:p-4"
          style={{ background: `color-mix(in srgb, ${color} 8%, var(--surface))`, borderColor: `color-mix(in srgb, ${color} 22%, transparent)` }}
        >
          <Watermark icon={Icon} color={color} className="-bottom-4 -right-3 size-16" />
          <IconTile color={color} size="sm">
            <Icon className="size-4" />
          </IconTile>
          <span className="min-w-0">
            <span className="block truncate font-display text-xl font-semibold text-fg">
              <AnimatedNumber value={value} />
              {suffix}
            </span>
            <span className="block text-xs leading-tight text-muted">{label}</span>
          </span>
        </StaggerItem>
      ))}
    </Stagger>
  );
}

/** One row per mode, with a bar showing its share of the player's points. */
function ModeBreakdown({ stats }: { stats: UserStats }) {
  const top = Math.max(1, ...stats.modes.map((m) => m.total_score));
  return (
    <Stagger className="flex flex-col gap-2" delay={0.15}>
      {stats.modes.map((m) => {
        const { icon: Icon, color } = modeMeta(m.game_mode);
        return (
          <StaggerItem key={m.game_mode}>
            <div className={clsx(ROW, "relative isolate overflow-hidden")}>
              <Watermark icon={Icon} color={color} className="-right-3 -top-4 size-20" />
              <div className="flex items-center gap-3">
                <IconTile color={color} size="sm">
                  <Icon className="size-4" />
                </IconTile>
                <span className="min-w-0 flex-1">
                  <span className="block truncate font-medium text-fg">{modeLabel(m.game_mode)}</span>
                  <span className="block truncate text-xs text-muted">
                    {m.games_played} played · {formatPercent(m.accuracy)} accuracy · best {formatNumber(m.best_score)}
                  </span>
                </span>
                <span className="font-display text-lg font-semibold tabular-nums text-accent">{formatNumber(m.total_score)}</span>
              </div>
              <div className="mt-3 h-1.5 overflow-hidden rounded-full bg-surface-2">
                <motion.div
                  className="h-full rounded-full"
                  style={{ background: color }}
                  initial={{ width: 0 }}
                  animate={{ width: `${(m.total_score / top) * 100}%` }}
                  transition={{ duration: 0.8, delay: 0.3, ease: [0.22, 1, 0.36, 1] }}
                />
              </div>
            </div>
          </StaggerItem>
        );
      })}
    </Stagger>
  );
}

function MultiplayerCard({ stats }: { stats: MultiplayerStats }) {
  if (stats.games === 0) {
    return (
      <Card className="flex items-center gap-3 text-sm text-muted">
        <Swords className="size-5 shrink-0" />
        <span>
          No live games yet —{" "}
          <Link href="/multiplayer" className="font-medium text-primary hover:underline">
            play a 1v1 or a room
          </Link>
          .
        </span>
      </Card>
    );
  }
  const tiles = [
    { label: "Games", value: formatNumber(stats.games) },
    { label: "Wins", value: formatNumber(stats.wins) },
    { label: "Losses", value: formatNumber(stats.losses) },
    { label: "Draws", value: formatNumber(stats.draws) },
    { label: "Win rate", value: formatPercent(stats.win_rate) },
  ];
  return (
    <div className="grid grid-cols-2 gap-3 sm:grid-cols-5">
      {tiles.map((t) => (
        <div key={t.label} className={clsx(ROW, "text-center")}>
          <p className="font-display text-2xl font-semibold tabular-nums text-fg">{t.value}</p>
          <p className="text-xs text-muted">{t.label}</p>
        </div>
      ))}
    </div>
  );
}

function HistoryRow({ item }: { item: QuizHistoryItem }) {
  const source = SOURCES[item.source_type];
  const live = item.match ? (item.match.player_count === 2 ? LIVE_MODES.battle : LIVE_MODES.room) : null;
  // Live games are named by their live mode; non-classic by game mode; classic by song source (as the app).
  const mode = live ?? (item.game_mode === "classic" ? source : GAME_MODES[item.game_mode]);
  const Icon = mode?.icon ?? source.icon;
  const answered = item.correct_answers + item.wrong_answers;
  const difficulty = item.difficulty[0].toUpperCase() + item.difficulty.slice(1);
  return (
    <div className={clsx(ROW, "flex items-center gap-3")}>
      <IconTile color={mode?.color ?? source.color}>
        <Icon className="size-5" />
      </IconTile>
      <span className="min-w-0 flex-1">
        <span className="block truncate font-medium text-fg">{live ? live.name : (item.quiz_name ?? mode?.name ?? source.name)}</span>
        <span className="block truncate text-xs text-muted">
          {item.match?.placement ? `${ordinal(item.match.placement)} of ${item.match.player_count} · ` : ""}
          {difficulty} · {item.correct_answers}/{answered} correct · {timeAgo(item.completed_at)}
        </span>
      </span>
      <span className="font-display text-lg font-semibold tabular-nums text-accent">{formatNumber(item.score)}</span>
    </div>
  );
}
