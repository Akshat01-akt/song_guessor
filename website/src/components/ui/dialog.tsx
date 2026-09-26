"use client";

import { AnimatePresence, motion } from "motion/react";
import { useEffect } from "react";
import { IconTile } from "./card";
import { Button } from "./button";

type Props = {
  open: boolean;
  title: string;
  message?: string;
  icon?: React.ReactNode;
  accent?: string;
  confirmLabel?: string;
  cancelLabel?: string;
  onConfirm?: () => void;
  /** Omit to make the dialog non-dismissable (no cancel, no backdrop close). */
  onCancel?: () => void;
  children?: React.ReactNode;
};

export function Dialog({
  open,
  title,
  message,
  icon,
  accent = "var(--primary)",
  confirmLabel = "OK",
  cancelLabel = "Cancel",
  onConfirm,
  onCancel,
  children,
}: Props) {
  useEffect(() => {
    if (!open || !onCancel) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onCancel();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, onCancel]);

  return (
    <AnimatePresence>
      {open ? (
        <motion.div
          key="dialog"
          className="fixed inset-0 z-50 grid place-items-center p-4"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
        >
          <div className="absolute inset-0 bg-black/40 backdrop-blur-[2px]" onClick={onCancel} />
          <motion.div
            role="dialog"
            aria-modal="true"
            aria-label={title}
            initial={{ opacity: 0, y: 16, scale: 0.97 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 8, scale: 0.98 }}
            transition={{ type: "spring", stiffness: 380, damping: 32 }}
            className="relative w-full max-w-sm rounded-3xl border border-line bg-surface p-6 text-center shadow-soft"
          >
            {icon ? (
              <div className="mb-4 flex justify-center">
                <IconTile color={accent}>{icon}</IconTile>
              </div>
            ) : null}
            <h2 className="font-display text-2xl text-fg">{title}</h2>
            {message ? <p className="mt-2 text-sm text-muted">{message}</p> : null}
            {children ? <div className="mt-5">{children}</div> : null}
            <div className="mt-6 flex gap-3">
              {onCancel ? (
                <Button variant="secondary" full onClick={onCancel}>
                  {cancelLabel}
                </Button>
              ) : null}
              {onConfirm ? (
                <Button full onClick={onConfirm} style={{ background: accent }}>
                  {confirmLabel}
                </Button>
              ) : null}
            </div>
          </motion.div>
        </motion.div>
      ) : null}
    </AnimatePresence>
  );
}

/** Full-screen "working on it" overlay, e.g. while a quiz is generated. */
export function LoadingOverlay({ open, message }: { open: boolean; message: string }) {
  return (
    <AnimatePresence>
      {open ? (
        <motion.div
          key="loading"
          className="fixed inset-0 z-50 grid place-items-center bg-bg/70 backdrop-blur-sm"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
        >
          <motion.div
            initial={{ y: 8, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            className="flex flex-col items-center gap-4 rounded-3xl border border-line bg-surface px-8 py-7 shadow-soft"
          >
            <Equalizer playing />
            <p className="text-sm text-muted">{message}</p>
          </motion.div>
        </motion.div>
      ) : null}
    </AnimatePresence>
  );
}

export function Equalizer({ playing, color = "var(--primary)", bars = 5 }: { playing: boolean; color?: string; bars?: number }) {
  return (
    <span className="flex h-6 items-end gap-[3px]" aria-hidden>
      {Array.from({ length: bars }, (_, i) => (
        <span
          key={i}
          className={playing ? "eq-bar w-[3px] rounded-full" : "w-[3px] rounded-full"}
          style={{
            height: "100%",
            background: color,
            animationDelay: `${i * 0.13}s`,
            animationDuration: `${0.8 + (i % 3) * 0.2}s`,
            transform: playing ? undefined : "scaleY(0.25)",
            transformOrigin: "bottom",
            transition: "transform 300ms ease",
          }}
        />
      ))}
    </span>
  );
}
