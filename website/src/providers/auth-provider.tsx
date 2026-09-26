"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";
import { createContext, useCallback, useContext, useEffect, useMemo, useState } from "react";
import { setSessionExpiredHandler, tokens } from "@/lib/api";
import { authApi, userApi } from "@/lib/endpoints";
import type { TokenPair, User } from "@/lib/types";

type AuthState = {
  /** undefined while the saved session is being checked. */
  user: User | null | undefined;
  signIn: (pair: TokenPair) => Promise<void>;
  signOut: () => Promise<void>;
};

const AuthContext = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const queryClient = useQueryClient();
  // Tokens live in localStorage, so whether we have a session is only known after mount.
  const [hasToken, setHasToken] = useState<boolean | undefined>(undefined);

  // eslint-disable-next-line react-hooks/set-state-in-effect -- reads browser-only storage once on mount
  useEffect(() => setHasToken(tokens.access() !== null), []);

  const me = useQuery({ queryKey: ["me"], queryFn: userApi.me, enabled: hasToken === true, retry: false });

  const clearSession = useCallback(() => {
    tokens.clear();
    setHasToken(false);
    queryClient.clear();
  }, [queryClient]);

  useEffect(() => setSessionExpiredHandler(clearSession), [clearSession]);

  const signIn = useCallback(
    async (pair: TokenPair) => {
      tokens.save(pair);
      await queryClient.fetchQuery({ queryKey: ["me"], queryFn: userApi.me });
      setHasToken(true);
    },
    [queryClient],
  );

  const signOut = useCallback(async () => {
    const refresh = tokens.refresh();
    if (refresh) await authApi.logout(refresh).catch(() => {});
    clearSession();
  }, [clearSession]);

  const user = useMemo(() => {
    if (hasToken === undefined) return undefined;
    if (!hasToken) return null;
    if (me.data) return me.data;
    return me.isError ? null : undefined;
  }, [hasToken, me.data, me.isError]);

  return <AuthContext.Provider value={{ user, signIn, signOut }}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth must be used inside AuthProvider");
  return ctx;
}
