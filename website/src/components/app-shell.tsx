"use client";

import clsx from "clsx";
import { Gamepad2, House, Trophy, User } from "lucide-react";
import { motion } from "motion/react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { Brand } from "./brand";

const NAV = [
  { href: "/", label: "Home", icon: House },
  { href: "/play", label: "Play", icon: Gamepad2 },
  { href: "/leaderboard", label: "Ranks", icon: Trophy },
  { href: "/profile", label: "Profile", icon: User },
];

const isActive = (pathname: string, href: string) => (href === "/" ? pathname === "/" : pathname.startsWith(href));

/** Sidebar on desktop, bottom tab bar on small screens — like the app's HomeShell. */
export function AppShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();

  return (
    <div className="min-h-dvh md:grid md:grid-cols-[240px_1fr]">
      <aside className="sticky top-0 hidden h-dvh flex-col border-r border-line px-5 py-7 md:flex">
        <Link href="/" className="px-2">
          <Brand />
        </Link>
        <nav className="mt-10 flex flex-col gap-1">
          {NAV.map(({ href, label, icon: Icon }) => {
            const active = isActive(pathname, href);
            return (
              <Link
                key={href}
                href={href}
                className={clsx(
                  "relative flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm transition-colors",
                  active ? "text-fg" : "text-muted hover:text-fg",
                )}
              >
                {active ? (
                  <motion.span
                    layoutId="nav-active"
                    className="absolute inset-0 rounded-xl bg-surface-2"
                    transition={{ type: "spring", stiffness: 420, damping: 36 }}
                  />
                ) : null}
                <Icon className={clsx("relative size-[18px]", active && "text-primary")} />
                <span className="relative font-medium">{label}</span>
              </Link>
            );
          })}
        </nav>
      </aside>

      <main className="px-4 pb-28 pt-8 md:px-10 md:pb-16 md:pt-12">
        {/* Enter-only transition: App Router swaps children before an exit could finish. */}
        <motion.div
          key={pathname}
          initial={{ opacity: 0, y: 8 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.3, ease: [0.22, 1, 0.36, 1] }}
          className="mx-auto max-w-5xl"
        >
          {children}
        </motion.div>
      </main>

      <nav className="fixed inset-x-3 bottom-3 z-40 flex justify-around rounded-2xl border border-line bg-surface/90 p-1.5 shadow-soft backdrop-blur md:hidden">
        {NAV.map(({ href, label, icon: Icon }) => {
          const active = isActive(pathname, href);
          return (
            <Link
              key={href}
              href={href}
              className={clsx("relative flex flex-1 flex-col items-center gap-0.5 rounded-xl py-2 text-[11px]", active ? "text-primary" : "text-muted")}
            >
              {active ? (
                <motion.span layoutId="tab-active" className="absolute inset-0 rounded-xl bg-surface-2" transition={{ type: "spring", stiffness: 420, damping: 36 }} />
              ) : null}
              <Icon className="relative size-5" />
              <span className="relative font-medium">{label}</span>
            </Link>
          );
        })}
      </nav>
    </div>
  );
}
