"use client";

import { Plus, Shuffle, UserPlus } from "lucide-react";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card, IconTile } from "@/components/ui/card";
import { PageHeader } from "@/components/ui/misc";
import { useToast } from "@/components/ui/toast";
import { Watermark } from "@/components/ui/watermark";
import { errorText } from "@/lib/api";
import { roomApi } from "@/lib/endpoints";
import { LIVE_MODES } from "@/lib/meta";

export default function MultiplayerPage() {
  const router = useRouter();
  const toast = useToast();
  const [code, setCode] = useState("");
  const [checking, setChecking] = useState(false);

  async function join(e: React.FormEvent) {
    e.preventDefault();
    const clean = code.trim().toUpperCase();
    if (!/^[A-Z0-9]{6}$/.test(clean)) return toast("Room codes are 6 letters and numbers.");
    setChecking(true);
    try {
      const preview = await roomApi.preview(clean);
      if (preview.exists && preview.joinable) return router.push(`/room/${clean}`);
      toast(preview.exists ? "That room is full or its game has already started." : "No room with that code — check it and try again.");
    } catch (err) {
      toast(errorText(err));
    }
    setChecking(false);
  }

  return (
    <>
      <PageHeader title="Play live" subtitle="Same songs at the same moment — the fastest right answer scores most." />
      <div className="grid gap-4 lg:grid-cols-2">
        <LiveCard mode={LIVE_MODES.battle}>
          <Button full onClick={() => router.push("/quick-match")}>
            <Shuffle className="size-4" /> Find an opponent
          </Button>
          <Button full variant="secondary" onClick={() => router.push("/quiz/new?room=2")}>
            <UserPlus className="size-4" /> Challenge a friend
          </Button>
        </LiveCard>
        <LiveCard mode={LIVE_MODES.room}>
          <Button full onClick={() => router.push("/quiz/new?room=8")}>
            <Plus className="size-4" /> Create a room
          </Button>
          <form onSubmit={join} className="flex gap-2">
            <input
              value={code}
              onChange={(e) => setCode(e.target.value.toUpperCase())}
              maxLength={6}
              placeholder="Room code"
              aria-label="Room code"
              autoCapitalize="characters"
              className="h-11 min-w-0 flex-1 rounded-xl border border-line bg-surface px-3.5 text-sm uppercase tracking-[0.3em] text-fg outline-none placeholder:tracking-normal focus:border-primary"
            />
            <Button type="submit" variant="secondary" loading={checking}>
              Join
            </Button>
          </form>
        </LiveCard>
      </div>
    </>
  );
}

function LiveCard({ mode, children }: { mode: (typeof LIVE_MODES)[keyof typeof LIVE_MODES]; children: React.ReactNode }) {
  const Icon = mode.icon;
  return (
    <Card className="relative isolate flex flex-col gap-5 overflow-hidden">
      <Watermark icon={Icon} color={mode.color} className="-right-4 -top-6 size-28" />
      <div className="flex items-center gap-3">
        <IconTile color={mode.color}>
          <Icon className="size-5" />
        </IconTile>
        <span>
          <span className="block font-medium text-fg">{mode.name}</span>
          <span className="block text-sm text-muted">{mode.tagline}</span>
        </span>
      </div>
      <div className="flex flex-col gap-2">{children}</div>
    </Card>
  );
}
