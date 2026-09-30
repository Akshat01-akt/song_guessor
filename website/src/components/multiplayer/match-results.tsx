"use client";

import clsx from "clsx";
import { motion } from "motion/react";
import { useRouter } from "next/navigation";
import { Podium } from "@/components/podium";
import { Button } from "@/components/ui/button";
import { Avatar } from "@/components/ui/misc";
import { formatNumber, ordinal } from "@/lib/meta";
import type { RoomView } from "@/lib/room/room-state";
import type { ClientMessage, FinalStanding, GameOverMessage } from "@/lib/types";

export function MatchResults({ room, send, onLeave }: { room: RoomView; send: (message: ClientMessage) => void; onLeave: () => void }) {
  const router = useRouter();
  const over = room.gameOver!;
  const mine = over.standings.find((s) => s.user_id === room.you);
  const { title, subtitle } = headline(over, mine);
  const isHost = room.hostId === room.you;
  const stillHere = room.players.filter((p) => p.connected && !p.left).length;

  return (
    <div className="flex flex-col items-center text-center">
      <motion.h1 initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} className="font-display text-3xl text-fg">
        {title}
      </motion.h1>
      <p className="mt-1 text-sm text-muted">{subtitle}</p>

      <div className="mt-8 w-full">
        <Podium entries={over.standings.slice(0, 3).map((s) => ({ user_id: s.user_id, username: s.name, points: s.score }))} myId={room.you} />
      </div>

      <ol className="mt-6 flex w-full flex-col gap-2 text-left">
        {over.standings.map((s) => (
          <li key={s.user_id} className={clsx("flex items-center gap-3 rounded-2xl border bg-surface px-4 py-3 text-sm shadow-soft", s.user_id === room.you ? "border-primary" : "border-line")}>
            <span className="w-9 font-semibold text-muted">{ordinal(s.placement)}</span>
            <Avatar username={s.name} size={32} />
            <span className="min-w-0 flex-1">
              <span className="block truncate font-medium text-fg">{s.user_id === room.you ? "You" : s.name}</span>
              <span className="block truncate text-xs text-muted">
                {s.correct} correct · best streak {s.best_streak}
              </span>
            </span>
            <ResultBadge result={s.result} />
            <span className="w-14 text-right font-display text-lg font-semibold tabular-nums text-accent">{formatNumber(s.score)}</span>
          </li>
        ))}
      </ol>

      <div className="mt-8 flex w-full flex-col gap-3 sm:flex-row">
        {room.kind === "quick" ? (
          <Button full onClick={() => router.push("/quick-match")}>
            Find another opponent
          </Button>
        ) : isHost ? (
          <Button full disabled={stillHere < 2} onClick={() => send({ type: "play_again" })}>
            {stillHere < 2 ? "Everyone else left" : "Play again"}
          </Button>
        ) : (
          <p className="w-full self-center text-sm text-muted">Waiting for the host to play again…</p>
        )}
        <Button full variant="secondary" onClick={onLeave}>
          Leave
        </Button>
      </div>
    </div>
  );
}

function headline(over: GameOverMessage, mine?: FinalStanding) {
  if (!mine) return { title: "Game over", subtitle: "" };
  if (mine.result === "win") {
    return { title: "You win!", subtitle: over.reason === "completed" ? `${formatNumber(mine.score)} points` : "Everyone else left the game" };
  }
  if (mine.result === "draw") return { title: "It's a draw!", subtitle: `Tied at the top with ${formatNumber(mine.score)} points` };
  return { title: `You placed ${ordinal(mine.placement)}`, subtitle: `${formatNumber(mine.score)} points` };
}

function ResultBadge({ result }: { result: FinalStanding["result"] }) {
  const tone = { win: "text-success", draw: "text-[#c2a261]", loss: "text-muted" }[result];
  return <span className={clsx("text-xs font-semibold uppercase tracking-wide", tone)}>{result}</span>;
}
