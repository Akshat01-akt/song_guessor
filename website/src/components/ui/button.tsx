"use client";

import clsx from "clsx";
import { LoaderCircle } from "lucide-react";
import { motion, type HTMLMotionProps } from "motion/react";

type Variant = "primary" | "secondary" | "ghost" | "danger";

const styles: Record<Variant, string> = {
  primary: "bg-primary text-primary-fg hover:brightness-110 shadow-soft",
  secondary: "bg-surface text-fg border border-line hover:bg-surface-2",
  ghost: "text-muted hover:text-fg hover:bg-surface-2",
  danger: "bg-surface text-danger border border-line hover:bg-surface-2",
};

type Props = HTMLMotionProps<"button"> & { variant?: Variant; loading?: boolean; full?: boolean };

export function Button({ variant = "primary", loading, full, disabled, className, children, ...rest }: Props) {
  const inactive = disabled || loading;
  return (
    <motion.button
      whileHover={inactive ? undefined : { y: -1 }}
      whileTap={inactive ? undefined : { scale: 0.98 }}
      transition={{ duration: 0.15 }}
      disabled={inactive}
      className={clsx(
        "inline-flex h-11 items-center justify-center gap-2 rounded-xl px-5 text-sm font-medium transition-[filter,background-color,color] disabled:cursor-not-allowed disabled:opacity-50",
        styles[variant],
        full && "w-full",
        className,
      )}
      {...rest}
    >
      {loading ? <LoaderCircle className="size-4 animate-spin" /> : null}
      {children as React.ReactNode}
    </motion.button>
  );
}
