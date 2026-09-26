"use client";

import Image from "next/image";
import { AnimatePresence, motion } from "motion/react";
import { useEffect, useState } from "react";
import { SPLASH_KEY } from "@/lib/init-scripts";
import { useAuth } from "@/providers/auth-provider";
import { MusicBackdrop } from "./music-backdrop";
import { Equalizer } from "./ui/dialog";

const SEEN_KEY = SPLASH_KEY;
const MIN_MS = 1800;

/**
 * Songzy splash, once per browser session: the logo pops in over turning
 * light rays, neon sonar rings and orbiting sparkles, and stays until the
 * saved session has been checked (at least MIN_MS so it's actually seen).
 */
export function SplashGate({ children }: { children: React.ReactNode }) {
  const { user } = useAuth();
  const [visible, setVisible] = useState(true);
  const [minElapsed, setMinElapsed] = useState(false);

  useEffect(() => {
    let seen = false;
    try {
      seen = sessionStorage.getItem(SEEN_KEY) !== null;
    } catch {
      /* storage blocked — show it every time */
    }
    // Already seen this session: the init script has hidden it; drop it.
    // eslint-disable-next-line react-hooks/set-state-in-effect -- reads browser-only storage once on mount
    if (seen) return setVisible(false);
    const id = setTimeout(() => setMinElapsed(true), MIN_MS);
    return () => clearTimeout(id);
  }, []);

  const ready = minElapsed && user !== undefined;
  useEffect(() => {
    if (!ready) return;
    try {
      sessionStorage.setItem(SEEN_KEY, "1");
    } catch {
      /* fine — it just shows again next load */
    }
    // eslint-disable-next-line react-hooks/set-state-in-effect -- hides the overlay once both conditions hold
    setVisible(false);
  }, [ready]);

  return (
    <>
      {children}
      <AnimatePresence>
        {visible ? (
          <motion.div
            key="splash"
            data-theme="dark"
            role="status"
            aria-label="Loading Songzy"
            className="app-splash fixed inset-0 z-[100] isolate grid place-items-center overflow-hidden bg-[#111214] text-fg"
            exit={{ opacity: 0, scale: 1.04 }}
            transition={{ duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
          >
            <MusicBackdrop variant="auth" />
            <span aria-hidden className="splash-rays" />
            <div className="relative flex flex-col items-center">
              <div className="relative">
                <span aria-hidden className="splash-ring" />
                <span aria-hidden className="splash-ring [--ring:#ff8a3d] [animation-delay:1.1s]" />
                <span aria-hidden className="splash-orbit">
                  {Array.from({ length: 6 }, (_, i) => (
                    <span key={i} className="absolute" style={{ transform: `rotate(${i * 60}deg) translateX(118px)` }}>
                      <span className="wm-sparkle" style={{ animationDelay: `${i * 0.4}s` }} />
                    </span>
                  ))}
                </span>
                <motion.div
                  initial={{ scale: 0.4, opacity: 0 }}
                  animate={{ scale: [0.4, 1.06, 1], opacity: 1 }}
                  transition={{ duration: 0.8, ease: [0.34, 1.56, 0.64, 1] }}
                  className="splash-logo relative size-40 overflow-hidden rounded-[2.2rem] md:size-48 md:rounded-[2.6rem]"
                >
                  <Image src="/logo.png" alt="Songzy" fill sizes="192px" preload className="object-cover" />
                  <span aria-hidden className="hero-shimmer" />
                </motion.div>
              </div>
              <motion.p
                initial={{ opacity: 0, y: 10 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: 0.6, duration: 0.5 }}
                className="mt-10 text-white/70"
              >
                Guess the beat. Own the streak.
              </motion.p>
              <motion.span
                initial={{ opacity: 0, scale: 0.8 }}
                animate={{ opacity: 1, scale: 1 }}
                transition={{ delay: 0.9, duration: 0.4 }}
                className="mt-8 rounded-full border border-white/10 bg-white/5 px-5 py-2"
              >
                <Equalizer playing bars={5} color="#9b5cff" />
              </motion.span>
            </div>
          </motion.div>
        ) : null}
      </AnimatePresence>
    </>
  );
}
