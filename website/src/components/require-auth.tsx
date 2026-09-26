"use client";

import { useRouter } from "next/navigation";
import { useEffect } from "react";
import { useAuth } from "@/providers/auth-provider";
import { Equalizer } from "./ui/dialog";

/** Renders children only for a logged-in user; otherwise sends them to /login. */
export function RequireAuth({ children }: { children: React.ReactNode }) {
  const { user } = useAuth();
  const router = useRouter();

  useEffect(() => {
    if (user === null) router.replace("/login");
  }, [user, router]);

  if (!user) {
    return (
      <div className="grid min-h-dvh place-items-center">
        <Equalizer playing />
      </div>
    );
  }
  return <>{children}</>;
}
