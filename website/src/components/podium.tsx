"use client";

import clsx from "clsx";
import { Crown, UserRound } from "lucide-react";
import { motion } from "motion/react";
import { Card } from "@/components/ui/card";
import { Avatar, TierBadge } from "@/components/ui/misc";
import { formatNumber } from "@/lib/meta";

/** Anyone who can stand on a podium: leaderboard entries, a match's final standings. */
export type PodiumEntry = { user_id: string; username: string; points: number; tier?: string };

const MEDALS = ["#c2a261", "#9ea5ab", "#b08868"];

/** 2nd · 1st · 3rd with the winner raised; empty places keep #1 centred. */
export function Podium({ entries, myId }: { entries: PodiumEntry[]; myId?: string }) {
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
                    {entry.tier ? <TierBadge tier={entry.tier} compact /> : <span className="block h-[22px]" />}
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
