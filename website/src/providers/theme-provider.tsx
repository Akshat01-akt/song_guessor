"use client";

import { createContext, useCallback, useContext, useSyncExternalStore } from "react";
import { THEME_KEY } from "@/lib/init-scripts";

export type ThemeChoice = "system" | "light" | "dark";
const KEY = THEME_KEY;

// Dark is the default: with nothing saved the site is dark; "system" is an
// explicit choice to follow the OS. The pre-paint script is in lib/init-scripts.ts.

const listeners = new Set<() => void>();

function readChoice(): ThemeChoice {
  try {
    const t = localStorage.getItem(KEY);
    return t === "light" || t === "system" ? t : "dark";
  } catch {
    return "dark";
  }
}

const ThemeContext = createContext<{ theme: ThemeChoice; setTheme: (t: ThemeChoice) => void }>({
  theme: "dark",
  setTheme: () => {},
});

export function ThemeProvider({ children }: { children: React.ReactNode }) {
  const theme = useSyncExternalStore(
    (cb) => {
      listeners.add(cb);
      return () => listeners.delete(cb);
    },
    readChoice,
    () => "dark" as ThemeChoice,
  );

  const setTheme = useCallback((t: ThemeChoice) => {
    try {
      localStorage.setItem(KEY, t);
    } catch {
      /* storage blocked — applies for this visit only */
    }
    if (t === "system") delete document.documentElement.dataset.theme;
    else document.documentElement.dataset.theme = t;
    listeners.forEach((l) => l());
  }, []);

  return <ThemeContext.Provider value={{ theme, setTheme }}>{children}</ThemeContext.Provider>;
}

export const useTheme = () => useContext(ThemeContext);
