"use client";

import { motion } from "motion/react";
import { useRouter } from "next/navigation";
import { useEffect } from "react";
import { Brand } from "@/components/brand";
import { MusicBackdrop } from "@/components/music-backdrop";
import { Equalizer } from "@/components/ui/dialog";
import { safeNext } from "@/lib/redirect";
import { useAuth } from "@/providers/auth-provider";

export default function AuthLayout({ children }: { children: React.ReactNode }) {
  const { user } = useAuth();
  const router = useRouter();

  useEffect(() => {
    if (user) router.replace(safeNext(new URLSearchParams(window.location.search).get("next")));
  }, [user, router]);

  return (
    <div className="isolate grid min-h-dvh lg:grid-cols-[1.1fr_1fr]">
      <MusicBackdrop variant="auth" />
      <aside
        data-theme="dark"
        className="relative hidden overflow-hidden bg-[#141517] text-fg lg:flex lg:flex-col lg:justify-between lg:p-12"
      >
        <div className="relative">
          <Brand />
        </div>
        <motion.div
          initial={{ opacity: 0, y: 16 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.7, ease: [0.22, 1, 0.36, 1] }}
          className="relative max-w-md"
        >
          <p className="font-display text-5xl leading-[1.05] tracking-tight text-fg">
            Hear a few seconds.
            <br />
            <span className="text-primary">Name the song.</span>
          </p>
          <p className="mt-5 text-muted">
            Seven game modes, a daily challenge, and one leaderboard shared with the Songzy app.
          </p>
        </motion.div>
        <div className="relative flex items-end gap-6 opacity-70">
          <Equalizer playing bars={14} />
          <Equalizer playing bars={9} color="var(--accent)" />
        </div>
        {/* soft background shapes */}
        <motion.div
          aria-hidden
          className="pointer-events-none absolute -right-24 -top-24 size-[28rem] rounded-full bg-primary/20 blur-3xl"
          animate={{ x: [0, -24, 0], y: [0, 18, 0] }}
          transition={{ duration: 18, repeat: Infinity, ease: "easeInOut" }}
        />
        <motion.div
          aria-hidden
          className="pointer-events-none absolute -bottom-32 left-10 size-96 rounded-full bg-accent/15 blur-3xl"
          animate={{ x: [0, 20, 0], y: [0, -14, 0] }}
          transition={{ duration: 22, repeat: Infinity, ease: "easeInOut" }}
        />
      </aside>

      <main className="flex items-center justify-center px-4 py-12">
        <motion.div
          initial={{ opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
          className="w-full max-w-sm"
        >
          <div className="mb-10 lg:hidden">
            <Brand />
          </div>
          {children}
        </motion.div>
      </main>
    </div>
  );
}
