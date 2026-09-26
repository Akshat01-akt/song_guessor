"use client";

import { ArrowRight } from "lucide-react";
import { useRouter } from "next/navigation";
import { QuickPlayHero } from "@/components/quick-play-hero";
import { TimeOfDayCard } from "@/components/time-of-day-card";
import { HoverCard, IconTile, Stagger } from "@/components/ui/card";
import { SectionLabel } from "@/components/ui/misc";
import { quizApi } from "@/lib/endpoints";
import { SOURCES } from "@/lib/meta";
import { useDaily, useLaunchQuiz } from "@/lib/queries";
import type { QuizSourceType } from "@/lib/types";
import { useAuth } from "@/providers/auth-provider";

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
      <TimeOfDayCard username={user?.username ?? ""} />

      <QuickPlayHero onClick={quickPlay} busy={busy} />

      <SectionLabel>Choose a mode</SectionLabel>
      <Stagger className="grid gap-3 sm:grid-cols-2" delay={0.15}>
        {shortcuts.map(({ source, href, badge }) => {
          const meta = SOURCES[source];
          const Icon = meta.icon;
          return (
            <HoverCard key={source} accent={meta.color} watermark={Icon} onClick={() => router.push(href)} className="flex items-center gap-4">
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
