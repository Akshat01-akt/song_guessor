"use client";

import { Moon, Sun, Sunrise, Sunset, type LucideIcon } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useEffect, useState } from "react";

export type DayPeriod = "morning" | "afternoon" | "evening" | "night";

/** Same boundaries as the app's home header: 5–12, 12–17, 17–21, 21–5. */
export function periodFor(hour: number): DayPeriod {
  if (hour >= 5 && hour < 12) return "morning";
  if (hour >= 12 && hour < 17) return "afternoon";
  if (hour >= 17 && hour < 21) return "evening";
  return "night";
}

const SCENES: Record<DayPeriod, { greeting: string; label: string; icon: LucideIcon; sky: string }> = {
  morning: {
    greeting: "Good morning",
    label: "Morning",
    icon: Sunrise,
    sky: "linear-gradient(180deg, #6fa3d8 0%, #9cc3e6 40%, #f7c6a3 78%, #ffb37d 100%)",
  },
  afternoon: {
    greeting: "Good afternoon",
    label: "Afternoon",
    icon: Sun,
    sky: "linear-gradient(180deg, #2f7fcf 0%, #4f9ee0 45%, #8fcaf2 100%)",
  },
  evening: {
    greeting: "Good evening",
    label: "Evening",
    icon: Sunset,
    sky: "linear-gradient(180deg, #2c2352 0%, #6b3a6e 40%, #c85b62 72%, #f39a55 100%)",
  },
  night: {
    greeting: "Hey night owl",
    label: "Night",
    icon: Moon,
    sky: "linear-gradient(180deg, #070b1f 0%, #121a3d 55%, #1f2c5a 100%)",
  },
};

// Star positions [left %, top %, delay s] for evening (first few) and night (all).
const STARS: [number, number, number][] = [
  [8, 14, 0], [18, 34, 1.2], [27, 10, 2.4], [39, 24, 0.6], [47, 8, 1.8], [58, 30, 3.0],
  [66, 12, 0.9], [74, 40, 2.1], [83, 18, 1.5], [91, 32, 2.7], [13, 52, 3.3], [35, 46, 0.3],
];

function useNow(intervalMs: number) {
  const [now, setNow] = useState(() => new Date());
  useEffect(() => {
    const id = setInterval(() => setNow(new Date()), intervalMs);
    return () => clearInterval(id);
  }, [intervalMs]);
  return now;
}

/**
 * Home's greeting card. Its background is an animated sky for the time of
 * day: sunrise with birds, a bright midday sun with clouds, a sunset behind
 * hills, or a moonlit night with shooting stars. Updates as the hour turns.
 */
export function TimeOfDayCard({ username }: { username: string }) {
  const now = useNow(30_000);
  const period = periodFor(now.getHours());
  const scene = SCENES[period];
  const Icon = scene.icon;
  const time = now.toLocaleTimeString("en-US", { hour: "numeric", minute: "2-digit" });

  return (
    <section className="hero-anim relative isolate overflow-hidden rounded-3xl p-6 text-white shadow-soft md:p-8">
      <AnimatePresence initial={false}>
        <motion.div
          key={period}
          aria-hidden
          className={`sky sky-${period} absolute inset-0 -z-10`}
          style={{ background: scene.sky }}
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={{ duration: 1.2 }}
        >
          <Scene period={period} />
        </motion.div>
      </AnimatePresence>
      {/* keeps the text readable over bright skies */}
      <span aria-hidden className="absolute inset-0 -z-10 bg-gradient-to-r from-black/30 via-black/10 to-transparent" />

      <motion.span
        key={`chip-${period}`}
        initial={{ opacity: 0, y: -6 }}
        animate={{ opacity: 1, y: 0 }}
        className="inline-flex items-center gap-1.5 rounded-full bg-white/20 px-3 py-1 text-xs font-medium backdrop-blur-sm"
      >
        <Icon className="size-3.5" />
        {scene.label} · <span className="tabular-nums">{time}</span>
      </motion.span>
      <p className="mt-4 text-white/85 [text-shadow:0_1px_8px_rgb(0_0_0/0.3)]">{scene.greeting},</p>
      <h1 aria-label={username} className="font-display text-4xl tracking-tight [text-shadow:0_2px_12px_rgb(0_0_0/0.35)] md:text-5xl">
        {[...username].map((ch, i) => (
          <motion.span
            key={i}
            aria-hidden
            className="inline-block"
            initial={{ opacity: 0, y: -14, rotate: -8 }}
            animate={{ opacity: 1, y: 0, rotate: 0 }}
            transition={{ type: "spring", stiffness: 420, damping: 18, delay: 0.1 + i * 0.035 }}
          >
            {ch}
          </motion.span>
        ))}
      </h1>
    </section>
  );
}

function Scene({ period }: { period: DayPeriod }) {
  const hills = {
    morning: ["#8fb58a", "#6f9a6e"],
    afternoon: ["#79b06f", "#5b9456"],
    evening: ["#4a2c4f", "#2f1d38"],
    night: ["#141c3a", "#0b1128"],
  }[period];

  return (
    <>
      {period === "night" || period === "evening"
        ? STARS.slice(0, period === "night" ? STARS.length : 5).map(([x, y, d], i) => (
            <span key={i} className="sky-star" style={{ left: `${x}%`, top: `${y}%`, animationDelay: `${d}s` }} />
          ))
        : null}

      {period === "night" ? (
        <>
          <span className="sky-moon" />
          <span className="sky-shooting" />
          <span className="sky-shooting" style={{ animationDelay: "4.5s", top: "28%", left: "40%" }} />
        </>
      ) : (
        <span className={`sky-sun sky-sun-${period}`}>
          <span className="sky-rays" />
        </span>
      )}

      {period !== "night" ? (
        <>
          <span className="sky-cloud" style={{ top: "18%", animationDuration: period === "afternoon" ? "38s" : "55s" }} />
          <span className="sky-cloud sky-cloud-sm" style={{ top: "40%", animationDelay: "-22s", animationDuration: period === "afternoon" ? "30s" : "46s" }} />
        </>
      ) : null}

      {period === "morning"
        ? [0, 1, 2].map((i) => (
            <svg key={i} className="sky-bird" viewBox="0 0 20 8" style={{ top: `${20 + i * 7}%`, animationDelay: `${-i * 1.3}s`, width: 16 - i * 3 }}>
              <path d="M0 6 Q5 0 10 5 Q15 0 20 6" fill="none" stroke="#2b3a4a" strokeWidth="1.6" strokeLinecap="round" />
            </svg>
          ))
        : null}

      <svg className="absolute inset-x-0 bottom-0 h-16 w-full md:h-20" viewBox="0 0 400 60" preserveAspectRatio="none">
        <path d="M0 40 Q60 12 130 34 T260 30 T400 26 V60 H0Z" fill={hills[0]} />
        <path d="M0 52 Q90 30 190 48 T400 44 V60 H0Z" fill={hills[1]} />
      </svg>
    </>
  );
}
