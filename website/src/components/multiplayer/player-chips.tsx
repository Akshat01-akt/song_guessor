"use client";

import clsx from "clsx";
import { Check, Crown, WifiOff } from "lucide-react";
import { motion } from "motion/react";
import { Avatar } from "@/components/ui/misc";
import type { RoomPlayer } from "@/lib/types";

/** Everyone in the room: ✓ once they've answered, dimmed while reconnecting, struck through once they've left. */
export function PlayerChips({ players, you, hostId, showAnswered }: { players: RoomPlayer[]; you: string; hostId: string; showAnswered: boolean }) {
  return (
    <ul className="flex flex-wrap gap-2">
      {players.map((p) => (
        <motion.li
          key={p.user_id}
          layout
          initial={{ opacity: 0, scale: 0.9 }}
          animate={{ opacity: p.left ? 0.45 : p.connected ? 1 : 0.6, scale: 1 }}
          className={clsx(
            "flex items-center gap-2 rounded-full border bg-surface py-1 pl-1 pr-3 text-sm",
            p.user_id === you ? "border-primary" : "border-line",
            p.left && "line-through",
          )}
        >
          <span className="relative">
            <Avatar username={p.name} size={26} />
            {showAnswered && p.answered ? (
              <motion.span
                initial={{ scale: 0 }}
                animate={{ scale: 1 }}
                className="absolute -bottom-1 -right-1 grid size-4 place-items-center rounded-full bg-success text-primary-fg"
              >
                <Check className="size-3" />
              </motion.span>
            ) : null}
          </span>
          <span className="max-w-28 truncate text-fg">{p.user_id === you ? "You" : p.name}</span>
          {p.user_id === hostId ? <Crown className="size-3.5 text-[#c2a261]" aria-label="Host" /> : null}
          {!p.connected && !p.left ? <WifiOff className="size-3.5 text-muted" aria-label="Reconnecting" /> : null}
        </motion.li>
      ))}
    </ul>
  );
}
