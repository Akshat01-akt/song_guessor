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

type Size = "md" | "sm" | "icon" | "icon-sm";

// Sizes live here rather than in callers' className: two conflicting
// utilities (px-5 vs px-0) have no guaranteed winner in Tailwind.
const sizes: Record<Size, string> = {
  md: "h-11 px-5",
  sm: "h-9 px-3.5",
  icon: "size-10 shrink-0",
  "icon-sm": "size-9 shrink-0",
};

type Props = HTMLMotionProps<"button"> & { variant?: Variant; size?: Size; loading?: boolean; full?: boolean };

export function Button({ variant = "primary", size = "md", loading, full, disabled, className, children, ...rest }: Props) {
  const inactive = disabled || loading;
  return (
    <motion.button
      whileHover={inactive ? undefined : { y: -1 }}
      whileTap={inactive ? undefined : { scale: 0.98 }}
      transition={{ duration: 0.15 }}
      disabled={inactive}
      className={clsx(
        "inline-flex items-center justify-center gap-2 rounded-xl text-sm font-medium [&_svg]:shrink-0 transition-[filter,background-color,color] disabled:cursor-not-allowed disabled:opacity-50",
        styles[variant],
        sizes[size],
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
