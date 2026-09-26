"use client";

import { ArrowRight, Play } from "lucide-react";
import { motion } from "motion/react";
import { useRouter } from "next/navigation";
import { HoverCard, IconTile, Stagger } from "@/components/ui/card";
import { Equalizer } from "@/components/ui/dialog";
import { SectionLabel } from "@/components/ui/misc";
import { quizApi } from "@/lib/endpoints";
import { SOURCES } from "@/lib/meta";
import { useDaily, useLaunchQuiz } from "@/lib/queries";
import type { QuizSourceType } from "@/lib/types";
import { useAuth } from "@/providers/auth-provider";

function greeting() {
  const h = new Date().getHours();
  return h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
}

export default function HomePage() {
  const { user } = useAuth();
  const router = useRouter();
  const daily = useDaily();
  const { launch, busy, overlay } = useLaunchQuiz();

  // Same defaults as the app's Quick Play: random songs, medium, 10 questions.
  const quickPlay = () =>
    launch(() => quizApi.create({ source_type: "random", difficulty: "medium", question_count: 10 }));

  const dailyBadge = { available: "New", in_progress: "Started", completed: "Done" }[daily.data?.status ?? "available"];
  const shortcuts: { source: QuizSourceType; href: string; badge?: string }[] = [
    { source: "artist", href: "/quiz/new?source=artist" },
    { source: "genre", href: "/quiz/new?source=genre" },
    { source: "playlist", href: "/quiz/new?source=playlist" },
    { source: "daily", href: "/daily", badge: daily.data ? dailyBadge : undefined },
  ];

  return (
    <>
      {overlay}
      <motion.div initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4 }}>
        <p className="text-muted">{greeting()},</p>
        <h1 className="font-display text-4xl tracking-tight text-fg md:text-5xl">{user?.username}</h1>
      </motion.div>

      <motion.button
        onClick={quickPlay}
        disabled={busy}
        initial={{ opacity: 0, y: 14 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.5, delay: 0.08, ease: [0.22, 1, 0.36, 1] }}
        whileHover={{ y: -3 }}
        whileTap={{ scale: 0.99 }}
        className="group relative mt-8 w-full overflow-hidden rounded-3xl bg-primary p-7 text-left text-primary-fg shadow-soft md:p-9"
      >
        <div className="pointer-events-none absolute -right-10 -top-16 size-64 rounded-full bg-white/10 blur-2xl" />
        <div className="relative flex items-end justify-between gap-6">
          <div>
            <span className="inline-flex items-center gap-2 rounded-full bg-white/15 px-3 py-1 text-xs font-medium">
              <Equalizer playing bars={3} color="currentColor" /> Quick Play
            </span>
            <p className="mt-5 font-display text-3xl md:text-4xl">Jump straight in</p>
            <p className="mt-1.5 opacity-80">Random songs, medium difficulty — 10 questions.</p>
          </div>
          <span className="grid size-14 shrink-0 place-items-center rounded-full bg-primary-fg text-primary transition-transform group-hover:scale-105">
            <Play className="ml-0.5 size-6 fill-current" />
          </span>
        </div>
      </motion.button>

      <SectionLabel>Choose a mode</SectionLabel>
      <Stagger className="grid gap-3 sm:grid-cols-2" delay={0.15}>
        {shortcuts.map(({ source, href, badge }) => {
          const meta = SOURCES[source];
          const Icon = meta.icon;
          return (
            <HoverCard key={source} onClick={() => router.push(href)} className="flex items-center gap-4">
              <IconTile color={meta.color}>
                <Icon className="size-5" />
              </IconTile>
              <span className="flex-1">
                <span className="flex items-center gap-2 font-medium text-fg">
                  {meta.name}
                  {badge ? (
                    <span className="rounded-full bg-surface-2 px-2 py-0.5 text-[11px] font-medium text-muted">{badge}</span>
                  ) : null}
                </span>
                <span className="block text-sm text-muted">{meta.tagline}</span>
              </span>
              <ArrowRight className="size-4 text-muted" />
            </HoverCard>
          );
        })}
      </Stagger>
    </>
  );
}
