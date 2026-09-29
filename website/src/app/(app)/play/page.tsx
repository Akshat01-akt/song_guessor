"use client";

import { Library } from "lucide-react";
import { useRouter } from "next/navigation";
import { HoverCard, IconTile, Stagger } from "@/components/ui/card";
import { ErrorState, PageHeader, SectionLabel, Skeleton } from "@/components/ui/misc";
import { errorText } from "@/lib/api";
import { quizApi } from "@/lib/endpoints";
import { COMING_SOON, formatNumber, GAME_MODE_ORDER, GAME_MODES, LIVE_MODES, PACK_ICONS } from "@/lib/meta";
import { useLaunchQuiz, usePacks } from "@/lib/queries";

export default function PlayPage() {
  const router = useRouter();
  const packs = usePacks();
  const { launch, busy, overlay } = useLaunchQuiz();

  return (
    <>
      {overlay}
      <PageHeader title="Play" subtitle="Pick how you want to play, then choose the songs." />

      <SectionLabel>Game modes</SectionLabel>
      <Stagger className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
        {GAME_MODE_ORDER.map((mode) => {
          const meta = GAME_MODES[mode];
          const Icon = meta.icon;
          return (
            <HoverCard key={mode} accent={meta.color} watermark={Icon} onClick={() => router.push(`/quiz/new?mode=${mode}`)} className="flex flex-col gap-4">
              <IconTile color={meta.color}>
                <Icon className="size-5" />
              </IconTile>
              <span>
                <span className="block font-medium text-fg">{meta.name}</span>
                <span className="block text-sm text-muted">{meta.tagline}</span>
              </span>
            </HoverCard>
          );
        })}
      </Stagger>

      <SectionLabel>Quiz packs</SectionLabel>
      {packs.isPending ? (
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          {[0, 1, 2].map((i) => (
            <Skeleton key={i} className="h-24" />
          ))}
        </div>
      ) : packs.isError ? (
        <ErrorState message={errorText(packs.error)} onRetry={() => packs.refetch()} />
      ) : packs.data.length === 0 ? (
        <p className="text-sm text-muted">No quiz packs available right now.</p>
      ) : (
        <Stagger className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          {packs.data.map((pack) => {
            const Icon = PACK_ICONS[pack.icon] ?? Library;
            // Pack colours come from the backend (tuned for the app) — soften them for the web palette.
            const color = `color-mix(in srgb, ${pack.accent_color} 55%, var(--muted))`;
            return (
              <HoverCard
                key={pack.id}
                accent={color}
                watermark={Icon}
                disabled={busy}
                onClick={() => launch(() => quizApi.createPackQuiz(pack.id))}
                className="flex items-center gap-4"
              >
                <IconTile color={color}>
                  <Icon className="size-5" />
                </IconTile>
                <span className="min-w-0 flex-1">
                  <span className="block truncate font-medium text-fg">{pack.title}</span>
                  <span className="block text-sm capitalize text-muted">
                    {pack.difficulty} · {pack.question_count} songs
                    {pack.times_played > 0 ? ` · played ${pack.times_played}×` : ""}
                  </span>
                </span>
                {pack.best_score !== null ? (
                  <span className="rounded-full bg-surface-2 px-2.5 py-1 text-xs text-muted">Best {formatNumber(pack.best_score)}</span>
                ) : null}
              </HoverCard>
            );
          })}
        </Stagger>
      )}

      <SectionLabel>Play live</SectionLabel>
      <Stagger className="grid gap-3 sm:grid-cols-2">
        {Object.values(LIVE_MODES).map((mode) => {
          const Icon = mode.icon;
          return (
            <HoverCard key={mode.name} accent={mode.color} watermark={Icon} onClick={() => router.push("/multiplayer")} className="flex items-center gap-4">
              <IconTile color={mode.color}>
                <Icon className="size-5" />
              </IconTile>
              <span className="min-w-0 flex-1">
                <span className="block font-medium text-fg">{mode.name}</span>
                <span className="block text-sm text-muted">{mode.tagline}</span>
              </span>
              <span className="rounded-full bg-[color-mix(in_srgb,var(--danger)_14%,transparent)] px-2.5 py-1 text-xs font-semibold text-danger">Live</span>
            </HoverCard>
          );
        })}
      </Stagger>

      <SectionLabel>Coming soon</SectionLabel>
      <Stagger className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        {COMING_SOON.map(({ name, tagline, icon: Icon }) => (
          <HoverCard key={name} disabled accent="var(--muted)" watermark={Icon} className="flex flex-col gap-3 opacity-60">
            <span className="flex items-center justify-between">
              <IconTile color="var(--muted)" size="sm">
                <Icon className="size-4" />
              </IconTile>
              <span className="rounded-full border border-line px-2 py-0.5 text-[11px] text-muted">Soon</span>
            </span>
            <span>
              <span className="block text-sm font-medium text-fg">{name}</span>
              <span className="block text-xs text-muted">{tagline}</span>
            </span>
          </HoverCard>
        ))}
      </Stagger>
    </>
  );
}
