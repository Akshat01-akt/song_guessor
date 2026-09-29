"use client";

import { Check, Copy, Share2, Users } from "lucide-react";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { Segmented } from "@/components/ui/misc";
import { useToast } from "@/components/ui/toast";
import { DIFFICULTIES, SOURCES } from "@/lib/meta";
import type { RoomView } from "@/lib/room/room-state";
import type { ClientMessage, Difficulty, RoomSettings } from "@/lib/types";
import { PlayerChips } from "./player-chips";

const COUNTS = ["5", "10", "15", "20"];

export function Lobby({ room, send }: { room: RoomView; send: (message: ClientMessage) => void }) {
  const toast = useToast();
  const [copied, setCopied] = useState(false);
  const isHost = room.hostId === room.you;
  const connected = room.players.filter((p) => p.connected).length;
  const settings = room.settings;
  const editable = isHost && room.kind === "private" && settings.source_type !== "pack";
  const change = (patch: Partial<RoomSettings>) => send({ type: "update_settings", settings: { ...settings, ...patch } });
  const link = () => `${window.location.origin}/room/${room.code}`;

  async function copy() {
    try {
      await navigator.clipboard.writeText(link());
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    } catch {
      toast(`Couldn't copy — the room code is ${room.code}`);
    }
  }

  async function share() {
    if (!navigator.share) return copy();
    await navigator.share({ title: "Join my Songzy room", text: `Room code ${room.code}`, url: link() }).catch(() => {});
  }

  return (
    <div className="flex flex-col gap-6">
      <Card className="text-center">
        <p className="text-xs uppercase tracking-[0.2em] text-muted">Room code</p>
        <p className="mt-2 font-display text-4xl tracking-[0.25em] text-fg sm:text-5xl">{room.code}</p>
        <div className="mt-4 flex justify-center gap-2">
          <Button variant="secondary" size="sm" onClick={copy}>
            {copied ? <Check className="size-4" /> : <Copy className="size-4" />}
            {copied ? "Copied" : "Copy link"}
          </Button>
          <Button variant="secondary" size="sm" onClick={share}>
            <Share2 className="size-4" /> Share
          </Button>
        </div>
      </Card>

      <section>
        <h2 className="mb-3 flex items-center gap-2 text-sm font-semibold text-fg">
          <Users className="size-4 text-muted" /> Players
          <span className="font-normal text-muted">
            {room.players.length}/{room.maxPlayers}
          </span>
        </h2>
        <PlayerChips players={room.players} you={room.you} hostId={room.hostId} showAnswered={false} />
      </section>

      <section>
        <h2 className="mb-3 text-sm font-semibold text-fg">Quiz</h2>
        <Card className="flex flex-col gap-4">
          <p className="text-sm text-muted">
            <span className="font-medium text-fg">{SOURCES[settings.source_type].name}</span> · Classic rules
            {settings.source_type === "pack" ? "" : ` · ${settings.question_count} songs · ${settings.difficulty}`}
          </p>
          {editable ? (
            <div className="flex flex-col gap-3">
              <Segmented
                options={DIFFICULTIES.map((d) => ({ value: d.value, label: d.label }))}
                value={settings.difficulty}
                onChange={(difficulty: Difficulty) => change({ difficulty })}
                layoutId="room-difficulty"
              />
              <Segmented
                options={COUNTS.map((n) => ({ value: n, label: `${n} songs` }))}
                value={String(settings.question_count)}
                onChange={(n) => change({ question_count: Number(n) })}
                layoutId="room-count"
              />
            </div>
          ) : null}
        </Card>
      </section>

      {isHost ? (
        <Button full disabled={connected < 2} onClick={() => send({ type: "start" })}>
          {connected < 2 ? "Waiting for another player…" : `Start game · ${connected} players`}
        </Button>
      ) : (
        <p className="text-center text-sm text-muted">Waiting for the host to start…</p>
      )}
    </div>
  );
}
