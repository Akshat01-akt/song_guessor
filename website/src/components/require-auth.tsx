"use client";

import { usePathname, useRouter } from "next/navigation";
import { useEffect } from "react";
import { useAuth } from "@/providers/auth-provider";
import { Equalizer } from "./ui/dialog";

/** Renders children only for a logged-in user; otherwise sends them to /login. */
export function RequireAuth({ children }: { children: React.ReactNode }) {
  const { user } = useAuth();
  const router = useRouter();

  const pathname = usePathname();

  useEffect(() => {
    // Remember the page (e.g. a shared room link) so login can come back to it.
    if (user === null) router.replace(pathname === "/" ? "/login" : `/login?next=${encodeURIComponent(pathname)}`);
  }, [user, router, pathname]);

  if (!user) {
    return (
      <div className="grid min-h-dvh place-items-center">
        <Equalizer playing />
      </div>
    );
  }
  return <>{children}</>;
}
