"use client";

import { Music, Music2, Play } from "lucide-react";
import { motion, useMotionValue, useSpring, useTransform } from "motion/react";
import { Equalizer } from "./ui/dialog";

/** Tilt toward the pointer (mouse only): spread the handlers and style onto a motion element. */
export function useTilt() {
  const px = useMotionValue(0);
  const py = useMotionValue(0);
  const rotateX = useSpring(useTransform(py, [-0.5, 0.5], [5, -5]), { stiffness: 200, damping: 20 });
  const rotateY = useSpring(useTransform(px, [-0.5, 0.5], [-7, 7]), { stiffness: 200, damping: 20 });
  return {
    onPointerMove: (e: React.PointerEvent<HTMLElement>) => {
      if (e.pointerType !== "mouse") return;
      const r = e.currentTarget.getBoundingClientRect();
      px.set((e.clientX - r.left) / r.width - 0.5);
      py.set((e.clientY - r.top) / r.height - 0.5);
    },
    onPointerLeave: () => {
      px.set(0);
      py.set(0);
    },
    style: { rotateX, rotateY, transformStyle: "preserve-3d" as const },
  };
}

/**
 * The "record player" decoration shared by Quick Play and the Profile name
 * card: drifting colour blobs, a light sweep, a record spinning on the right
 * (its tonearm drops on when the parent `group` is hovered) and an
 * equalizer strip. Place first inside a `group relative isolate overflow-hidden` box.
 */
export function VinylStage({ blob = "bg-accent/40", strip = "bg-primary-fg" }: { blob?: string; strip?: string }) {
  return (
    <>
      <motion.span
        aria-hidden
        className="absolute -left-20 -top-24 -z-10 size-72 rounded-full bg-white/15 blur-3xl"
        animate={{ x: [0, 60, 0], y: [0, 30, 0] }}
        transition={{ duration: 12, repeat: Infinity, ease: "easeInOut" }}
      />
      <motion.span
        aria-hidden
        className={`absolute -bottom-28 left-1/3 -z-10 size-72 rounded-full blur-3xl ${blob}`}
        animate={{ x: [0, -50, 0], y: [0, -20, 0] }}
        transition={{ duration: 15, repeat: Infinity, ease: "easeInOut" }}
      />
      <span aria-hidden className="hero-shimmer" />

      <span aria-hidden className="absolute -right-16 top-1/2 -z-10 hidden size-64 -translate-y-1/2 sm:block md:-right-10 md:size-72">
        <span className="spin-slow block size-full rounded-full shadow-[0_10px_40px_-10px_rgb(0_0_0/0.5)] [background:repeating-radial-gradient(circle,#1e1f22_0_3px,#2a2b2f_3px_4px)] transition-transform duration-500 group-hover:scale-105">
          <span className="absolute inset-[34%] grid place-items-center rounded-full bg-accent">
            <span className="size-3 rounded-full bg-[#1e1f22]" />
          </span>
          <span className="absolute inset-[12%] rounded-full [background:conic-gradient(from_20deg,transparent_0_15%,rgb(255_255_255/0.12)_20%,transparent_28%_65%,rgb(255_255_255/0.08)_70%,transparent_78%)]" />
        </span>
        <span className="absolute -top-6 right-6 h-40 w-2 origin-top rotate-[8deg] rounded-full bg-white/80 shadow transition-transform duration-700 ease-[cubic-bezier(0.34,1.56,0.64,1)] group-hover:rotate-[28deg]">
          <span className="absolute -bottom-2 -left-1.5 h-5 w-5 rounded-md bg-white" />
        </span>
      </span>

      <span aria-hidden className="absolute inset-x-0 bottom-0 -z-10 flex h-10 items-end justify-between gap-[3px] px-6 opacity-25">
        {Array.from({ length: 40 }, (_, i) => (
          <span
            key={i}
            className={`eq-bar w-[3px] rounded-t-full ${strip}`}
            style={{ height: `${35 + ((i * 41) % 65)}%`, animationDelay: `${-(i % 7) * 0.15}s`, animationDuration: `${0.9 + (i % 5) * 0.2}s` }}
          />
        ))}
      </span>
    </>
  );
}

/** Two sonar rings and three notes floating up out of whatever sits inside. */
export function SonarNotes({ children, color = "border-primary-fg/60", noteColor = "text-primary-fg" }: { children: React.ReactNode; color?: string; noteColor?: string }) {
  return (
    <span className="relative grid shrink-0 place-items-center">
      <span aria-hidden className={`hero-sonar absolute inset-0 rounded-full border-2 ${color}`} />
      <span aria-hidden className={`hero-sonar absolute inset-0 rounded-full border-2 ${color} [animation-delay:1.1s]`} />
      {[Music, Music2, Music].map((Icon, i) => (
        <Icon
          key={i}
          aria-hidden
          className={`hero-note absolute left-1/2 top-0 size-4 ${noteColor}`}
          style={{ animationDelay: `${i * 0.9}s`, "--nx": `${(i - 1) * 22}px` } as React.CSSProperties}
        />
      ))}
      {children}
    </span>
  );
}

/**
 * Home's Quick Play card: the record player stage, notes rising from a
 * pulsing play button, tilting toward the pointer on devices with a mouse.
 */
export function QuickPlayHero({ onClick, busy }: { onClick: () => void; busy: boolean }) {
  const tilt = useTilt();
  return (
    <div className="mt-8 [perspective:1200px]">
      <motion.button
        onClick={onClick}
        disabled={busy}
        {...tilt}
        initial={{ opacity: 0, y: 14 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.5, delay: 0.08, ease: [0.22, 1, 0.36, 1] }}
        whileTap={{ scale: 0.985 }}
        className="hero-anim group relative isolate w-full overflow-hidden rounded-3xl bg-primary p-7 text-left text-primary-fg shadow-soft md:p-9"
      >
        <VinylStage />
        <div className="relative flex items-end justify-between gap-6 sm:pr-48 md:pr-56">
          <div>
            <span className="inline-flex items-center gap-2 rounded-full bg-white/15 px-3 py-1 text-xs font-medium backdrop-blur-sm">
              <Equalizer playing bars={3} color="currentColor" /> Quick Play
            </span>
            <p className="mt-5 font-display text-3xl md:text-4xl">Jump straight in</p>
            <p className="mt-1.5 opacity-80">Random songs, medium difficulty — 10 questions.</p>
          </div>
          <SonarNotes>
            <span className="relative grid size-14 place-items-center rounded-full bg-primary-fg text-primary shadow-lg transition-transform duration-300 group-hover:scale-110">
              <Play className="ml-0.5 size-6 fill-current" />
            </span>
          </SonarNotes>
        </div>
      </motion.button>
    </div>
  );
}
