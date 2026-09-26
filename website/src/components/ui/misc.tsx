"use client";

import clsx from "clsx";
import { TriangleAlert } from "lucide-react";
import { animate, motion, useMotionValue, useTransform } from "motion/react";
import { useEffect } from "react";
import { formatNumber, TIERS } from "@/lib/meta";
import { Button } from "./button";

/** Counts up to `value` whenever it changes. */
export function AnimatedNumber({ value, className }: { value: number; className?: string }) {
  const mv = useMotionValue(0);
  const text = useTransform(mv, (v) => formatNumber(Math.round(v)));
  useEffect(() => {
    const controls = animate(mv, value, { duration: 0.8, ease: [0.22, 1, 0.36, 1] });
    return () => controls.stop();
  }, [mv, value]);
  return <motion.span className={clsx("tabular-nums", className)}>{text}</motion.span>;
}

export function PageHeader({ title, subtitle, children }: { title: string; subtitle?: string; children?: React.ReactNode }) {
  return (
    <motion.header
      initial={{ opacity: 0, y: 8 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.4, ease: [0.22, 1, 0.36, 1] }}
      className="mb-8 flex flex-wrap items-end justify-between gap-4"
    >
      <div>
        <h1 className="font-display text-3xl tracking-tight text-fg md:text-4xl">{title}</h1>
        {subtitle ? <p className="mt-1.5 text-muted">{subtitle}</p> : null}
      </div>
      {children}
    </motion.header>
  );
}

export function SectionLabel({ children }: { children: React.ReactNode }) {
  return <h2 className="mb-3 mt-10 text-xs font-semibold uppercase tracking-[0.14em] text-muted">{children}</h2>;
}

export function Skeleton({ className }: { className?: string }) {
  return <div className={clsx("animate-pulse rounded-2xl bg-surface-2", className)} />;
}

export function ErrorState({ message, onRetry }: { message: string; onRetry?: () => void }) {
  return (
    <div className="flex items-center gap-3 rounded-2xl border border-line bg-surface p-4 text-sm">
      <TriangleAlert className="size-5 shrink-0 text-danger" />
      <span className="flex-1 text-muted">{message}</span>
      {onRetry ? (
        <Button variant="ghost" size="sm" onClick={onRetry}>
          Retry
        </Button>
      ) : null}
    </div>
  );
}

export function TierBadge({ tier, compact }: { tier: string; compact?: boolean }) {
  const meta = TIERS[tier] ?? TIERS.bronze;
  const Icon = meta.icon;
  return (
    <span
      title={`${meta.label} tier`}
      className="inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-semibold"
      style={{ color: meta.color, background: `color-mix(in srgb, ${meta.color} 14%, transparent)` }}
    >
      <Icon className="size-3.5" />
      {compact ? null : meta.label}
    </span>
  );
}

/** Pill-style single choice, with a sliding highlight. */
export function Segmented<T extends string>({
  options,
  value,
  onChange,
  layoutId,
}: {
  options: { value: T; label: string }[];
  value: T;
  onChange: (v: T) => void;
  layoutId: string;
}) {
  return (
    <div className="inline-flex rounded-xl border border-line bg-surface p-1">
      {options.map((o) => (
        <button
          key={o.value}
          onClick={() => onChange(o.value)}
          className={clsx(
            "relative rounded-lg px-3.5 py-1.5 text-sm transition-colors",
            o.value === value ? "text-primary-fg" : "text-muted hover:text-fg",
          )}
        >
          {o.value === value ? (
            <motion.span
              layoutId={layoutId}
              className="absolute inset-0 rounded-lg bg-primary"
              transition={{ type: "spring", stiffness: 420, damping: 34 }}
            />
          ) : null}
          <span className="relative">{o.label}</span>
        </button>
      ))}
    </div>
  );
}

const AVATAR_COLORS = ["#7d9a86", "#a38bad", "#7e93ad", "#c2a261", "#79a3a0", "#c27f64", "#b87c83"];

/** Initial on a colour picked from the username, so each player keeps the same one. */
export function Avatar({ username, size = 40, ring }: { username: string; size?: number; ring?: string }) {
  const hash = [...username].reduce((h, c) => (h * 31 + c.charCodeAt(0)) >>> 0, 7);
  const color = AVATAR_COLORS[hash % AVATAR_COLORS.length];
  return (
    <span
      className="grid shrink-0 place-items-center rounded-full font-semibold text-white"
      style={{
        width: size,
        height: size,
        fontSize: size * 0.4,
        background: `linear-gradient(135deg, ${color}, color-mix(in srgb, ${color} 60%, #1e1f22))`,
        boxShadow: ring ? `0 0 0 3px var(--bg), 0 0 0 5px ${ring}` : undefined,
      }}
    >
      {username.slice(0, 1).toUpperCase() || "?"}
    </span>
  );
}
