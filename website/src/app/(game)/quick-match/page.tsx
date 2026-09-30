"use client";

import { Swords } from "lucide-react";
import { motion } from "motion/react";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { Button } from "@/components/ui/button";
import { Equalizer } from "@/components/ui/dialog";
import { Avatar, ErrorState } from "@/components/ui/misc";
import { renewAccessToken, tokens, wsUrl } from "@/lib/api";
import { LiveSocket } from "@/lib/room/live-socket";
import { useNow } from "@/lib/room/use-now";
import type { QuickMatchMessage } from "@/lib/types";

const LONELY_AFTER_S = 60;

type Search = { status: "searching" } | { status: "matched"; opponent: string } | { status: "error"; message: string };

export default function QuickMatchPage() {
  const router = useRouter();
  const [search, setSearch] = useState<Search>({ status: "searching" });
  const [startedAt] = useState(() => Date.now());
  const now = useNow(search.status === "searching", 1000);

  useEffect(() => {
    let timer: ReturnType<typeof setTimeout> | undefined;
    const socket = new LiveSocket<QuickMatchMessage>({
      url: wsUrl("/ws/quick-match"),
      token: tokens.access,
      renewToken: renewAccessToken,
      onConnection: () => {},
      onFatal: (_code, message) => setSearch({ status: "error", message }),
      onMessage: (msg) => {
        if (msg.type === "error") setSearch({ status: "error", message: msg.message });
        if (msg.type !== "matched") return;
        setSearch({ status: "matched", opponent: msg.opponent.name });
        timer = setTimeout(() => router.replace(`/room/${msg.room_code}`), 1200);
      },
    });
    socket.start();
    return () => {
      clearTimeout(timer);
      socket.stop(); // leaves the queue
    };
  }, [router]);

  const waited = Math.max(0, Math.floor((now - startedAt) / 1000));

  return (
    <div className="mx-auto flex min-h-dvh max-w-md flex-col items-center justify-center px-4 text-center">
      {search.status === "matched" ? (
        <motion.div initial={{ scale: 0.8, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} className="flex flex-col items-center">
          <Swords className="size-10 text-primary" />
          <h1 className="mt-4 font-display text-3xl text-fg">Opponent found</h1>
          <span className="mt-5 flex items-center gap-3 text-lg text-fg">
            <Avatar username={search.opponent} size={44} /> {search.opponent}
          </span>
        </motion.div>
      ) : search.status === "error" ? (
        <>
          <ErrorState message={search.message} />
          <Button variant="secondary" className="mt-4" onClick={() => router.push("/multiplayer")}>
            Back
          </Button>
        </>
      ) : (
        <>
          <div className="scale-[2.2]">
            <Equalizer playing />
          </div>
          <h1 className="mt-10 font-display text-3xl text-fg">Finding an opponent…</h1>
          <p className="mt-2 text-sm tabular-nums text-muted">{waited}s</p>
          {waited >= LONELY_AFTER_S ? (
            <div className="mt-6 flex flex-col items-center gap-3">
              <p className="text-sm text-muted">No one&apos;s around right now. Keep waiting, or play a friend instead.</p>
              <Button onClick={() => router.push("/quiz/new?room=2")}>Challenge a friend</Button>
            </div>
          ) : null}
          <Button variant="ghost" className="mt-8" onClick={() => router.push("/multiplayer")}>
            Cancel
          </Button>
        </>
      )}
    </div>
  );
}
