"use client";

import clsx from "clsx";
import { motion, stagger, type HTMLMotionProps, type Variants } from "motion/react";

export function Card({ className, ...rest }: React.HTMLAttributes<HTMLDivElement>) {
  return <div className={clsx("rounded-2xl border border-line bg-surface p-5 shadow-soft", className)} {...rest} />;
}

/** A card that lifts slightly on hover — for anything clickable. */
export function HoverCard({ className, ...rest }: HTMLMotionProps<"button">) {
  return (
    <motion.button
      variants={item}
      whileHover={{ y: -3 }}
      whileTap={{ scale: 0.985 }}
      transition={{ type: "spring", stiffness: 400, damping: 30 }}
      className={clsx(
        "rounded-2xl border border-line bg-surface p-5 text-left shadow-soft transition-colors hover:border-[color-mix(in_srgb,var(--primary)_40%,var(--line))] disabled:cursor-not-allowed disabled:opacity-60",
        className,
      )}
      {...rest}
    />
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
      className={clsx("grid shrink-0 place-items-center rounded-xl", size === "md" ? "size-11" : "size-9")}
      style={{ background: `color-mix(in srgb, ${color} 16%, transparent)`, color }}
    >
      {children}
    </span>
  );
}
