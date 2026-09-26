import clsx from "clsx";
import { formatNumber } from "@/lib/meta";
import type { LeaderboardEntry } from "@/lib/types";
import { Avatar, TierBadge } from "./ui/misc";

/** One ranked player (leaderboard and daily challenge), highlighted when it's the viewer. */
export function LeaderboardRow({ entry, isMe }: { entry: LeaderboardEntry; isMe: boolean }) {
  return (
    <div
      className={clsx(
        "flex items-center gap-3 rounded-2xl border bg-surface px-3 py-2.5 shadow-soft transition-colors sm:gap-4 sm:px-4",
        isMe ? "border-primary/50 bg-[color-mix(in_srgb,var(--primary)_8%,var(--surface))]" : "border-line hover:bg-surface-2",
      )}
    >
      <span className="w-8 text-center text-sm font-semibold tabular-nums text-muted">#{entry.rank}</span>
      <Avatar username={entry.username} size={36} />
      <span className="min-w-0 flex-1">
        <span className={clsx("block truncate font-medium", isMe ? "text-primary" : "text-fg")}>{isMe ? "You" : entry.username}</span>
      </span>
      <span className="hidden sm:inline-flex">
        <TierBadge tier={entry.tier} />
      </span>
      <span className="sm:hidden">
        <TierBadge tier={entry.tier} compact />
      </span>
      <span className="min-w-16 text-right font-display text-lg font-semibold tabular-nums text-accent">{formatNumber(entry.points)}</span>
    </div>
  );
}
