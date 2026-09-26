"use client";

import clsx from "clsx";
import { motion, stagger, type HTMLMotionProps, type Variants } from "motion/react";
import type { LucideIcon } from "lucide-react";
import { useState } from "react";
import { Watermark } from "./watermark";

export function Card({ className, ...rest }: React.HTMLAttributes<HTMLDivElement>) {
  return <div className={clsx("rounded-2xl border border-line bg-surface p-5 shadow-soft", className)} {...rest} />;
}

type Ripple = { id: number; x: number; y: number };

/**
 * A card for anything clickable. It lifts on hover, a glow in `accent` follows
 * the pointer and small equalizer bars rise along the bottom; a press sends a
 * ripple out from the touch point (the only effect on touch screens).
 * `watermark` adds a big faint corner icon animated to match its meaning.
 */
export function HoverCard({
  className,
  accent = "var(--primary)",
  style,
  children,
  onPointerMove,
  onPointerDown,
  disabled,
  watermark,
  ...rest
}: HTMLMotionProps<"button"> & { accent?: string; watermark?: LucideIcon }) {
  const [ripples, setRipples] = useState<Ripple[]>([]);

  const local = (e: React.PointerEvent<HTMLButtonElement>) => {
    const r = e.currentTarget.getBoundingClientRect();
    return { x: e.clientX - r.left, y: e.clientY - r.top };
  };

  return (
    <motion.button
      variants={item}
      whileHover={disabled ? undefined : { y: -3 }}
      whileTap={disabled ? undefined : { scale: 0.985 }}
      transition={{ type: "spring", stiffness: 400, damping: 30 }}
      disabled={disabled}
      onPointerMove={(e) => {
        const { x, y } = local(e);
        e.currentTarget.style.setProperty("--mx", `${x}px`);
        e.currentTarget.style.setProperty("--my", `${y}px`);
        onPointerMove?.(e);
      }}
      onPointerDown={(e) => {
        if (disabled) return;
        const ripple = { id: e.timeStamp, ...local(e) };
        setRipples((list) => [...list, ripple]);
        setTimeout(() => setRipples((list) => list.filter((r) => r.id !== ripple.id)), 700);
        onPointerDown?.(e);
      }}
      style={{ ...style, "--card-accent": accent } as React.CSSProperties}
      className={clsx(
        "hover-card relative isolate overflow-hidden rounded-2xl border border-line bg-surface p-5 text-left shadow-soft transition-colors hover:border-[color-mix(in_srgb,var(--card-accent)_45%,var(--line))] disabled:cursor-not-allowed disabled:opacity-60",
        className,
      )}
      {...rest}
    >
      <span aria-hidden className="card-spotlight" />
      {watermark ? <Watermark icon={watermark} color={accent} /> : null}
      <span aria-hidden className="card-eq">
        {Array.from({ length: 14 }, (_, i) => (
          <span key={i} style={{ animationDelay: `${-(i % 5) * 0.17}s`, animationDuration: `${0.8 + (i % 4) * 0.18}s` }} />
        ))}
      </span>
      {ripples.map((r) => (
        <span key={r.id} aria-hidden className="card-ripple" style={{ left: r.x, top: r.y }} />
      ))}
      {children as React.ReactNode}
    </motion.button>
  );
}

// Staggered entrance shared by lists and grids: wrap in <Stagger>, give
// children `variants={item}` (HoverCard already does).
export const item: Variants = {
  hidden: { opacity: 0, y: 10 },
  show: { opacity: 1, y: 0, transition: { duration: 0.35, ease: [0.22, 1, 0.36, 1] } },
};

export function Stagger({ className, delay = 0, ...rest }: HTMLMotionProps<"div"> & { delay?: number }) {
  return (
    <motion.div
      initial="hidden"
      animate="show"
      variants={{ hidden: {}, show: { transition: { delayChildren: stagger(0.05, { startDelay: delay }) } } }}
      className={className}
      {...rest}
    />
  );
}

export function StaggerItem(props: HTMLMotionProps<"div">) {
  return <motion.div variants={item} {...props} />;
}

/** Tinted icon tile used by mode/source cards. */
export function IconTile({ color, children, size = "md" }: { color: string; children: React.ReactNode; size?: "sm" | "md" }) {
  return (
    <span
      className={clsx("icon-tile grid shrink-0 place-items-center rounded-xl", size === "md" ? "size-11" : "size-9")}
      style={{ background: `color-mix(in srgb, ${color} 16%, transparent)`, color }}
    >
      {children}
    </span>
  );
}
