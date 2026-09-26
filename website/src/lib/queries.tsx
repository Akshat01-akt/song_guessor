"use client";

import { keepPreviousData, useQuery, useQueryClient } from "@tanstack/react-query";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { LoadingOverlay } from "@/components/ui/dialog";
import { useToast } from "@/components/ui/toast";
import { errorText } from "./api";
import { dailyApi, leaderboardApi, quizApi, userApi } from "./endpoints";
import type { LeaderboardMode, LeaderboardPeriod, Quiz } from "./types";

export const useStats = () => useQuery({ queryKey: ["stats"], queryFn: userApi.stats });
export const useHistory = () => useQuery({ queryKey: ["history"], queryFn: userApi.history });
export const usePacks = () => useQuery({ queryKey: ["packs"], queryFn: quizApi.packs });
export const useDaily = () => useQuery({ queryKey: ["daily"], queryFn: dailyApi.status });
export const useDailyLeaderboard = () => useQuery({ queryKey: ["daily", "leaderboard"], queryFn: dailyApi.leaderboard });
// Keeps the old board on screen while a new filter loads, and polls so ranks
// move while the page is open.
export const useLeaderboard = (period: LeaderboardPeriod, mode: LeaderboardMode) =>
  useQuery({
    queryKey: ["leaderboard", period, mode],
    queryFn: () => leaderboardApi.get(period, mode),
    placeholderData: keepPreviousData,
    refetchInterval: 60_000,
  });

/** Everything a finished quiz can change — same set the app invalidates. */
export const QUIZ_RESULT_KEYS = [["stats"], ["history"], ["leaderboard"], ["packs"], ["daily"]];

/**
 * Builds a quiz (any source) behind a loading overlay, then opens it.
 * The created quiz is seeded into the cache so the play page doesn't refetch it.
 */
export function useLaunchQuiz() {
  const router = useRouter();
  const queryClient = useQueryClient();
  const toast = useToast();
  const [message, setMessage] = useState<string | null>(null);

  async function launch(create: () => Promise<Quiz>, loadingMessage = "Building your quiz…") {
    setMessage(loadingMessage);
    try {
      const quiz = await create();
      queryClient.setQueryData(["quiz", quiz.id], quiz);
      router.push(`/quiz/${quiz.id}`);
    } catch (err) {
      toast(errorText(err));
      setMessage(null);
    }
  }

  return { launch, busy: message !== null, overlay: <LoadingOverlay open={message !== null} message={message ?? ""} /> };
}
