"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";
import { CalendarDays, Gauge, ListMusic, X } from "lucide-react";
import { useParams, useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { QuizGameplay } from "@/components/quiz/gameplay";
import { QuizResults } from "@/components/quiz/results";
import { Button } from "@/components/ui/button";
import { Dialog, Equalizer } from "@/components/ui/dialog";
import { ErrorState } from "@/components/ui/misc";
import { errorText } from "@/lib/api";
import { quizApi } from "@/lib/endpoints";
import { GAME_MODES } from "@/lib/meta";
import { QUIZ_RESULT_KEYS } from "@/lib/queries";
import { isEndless } from "@/lib/scoring";
import { useQuizEngine } from "@/lib/use-quiz-engine";
import type { Quiz } from "@/lib/types";

export default function QuizPlayPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const queryClient = useQueryClient();
  const quiz = useQuery({ queryKey: ["quiz", id], queryFn: () => quizApi.get(id), staleTime: Infinity });
  const { engine, state, begin } = useQuizEngine(quiz.data);
  const [confirmLeave, setConfirmLeave] = useState(false);

  const phase = state?.phase;
  const isDaily = quiz.data?.source_type === "daily";

  // A finished quiz changes stats, history, leaderboards, packs and the daily card.
  useEffect(() => {
    if (phase === "finished") QUIZ_RESULT_KEYS.forEach((queryKey) => queryClient.invalidateQueries({ queryKey }));
  }, [phase, queryClient]);

  const inProgress = phase === "playing" || phase === "locked";
  const exitTo = isDaily ? "/daily" : "/";
  const leave = () => (inProgress ? setConfirmLeave(true) : router.push(exitTo));

  if (quiz.isError) {
    return (
      <Centered>
        <ErrorState message={errorText(quiz.error)} onRetry={() => quiz.refetch()} />
      </Centered>
    );
  }

  if (!quiz.data || !engine || !state) {
    return (
      <Centered>
        <Equalizer playing />
      </Centered>
    );
  }

  const title =
    phase === "ready" || phase === "starting"
      ? "Get ready"
      : phase === "finished"
        ? "Results"
        : isEndless(quiz.data.game_mode)
          ? `Question ${state.questionIndex + 1}`
          : `Question ${state.questionIndex + 1} of ${quiz.data.questions.length}`;

  return (
    <div className="mx-auto min-h-dvh max-w-2xl px-4 pb-16 pt-5">
      <header className="mb-6 flex items-center gap-3">
        <Button variant="ghost" size="icon" aria-label="Leave quiz" onClick={leave}>
          <X className="size-5" />
        </Button>
        <span className="text-sm font-medium text-muted">{title}</span>
      </header>

      {phase === "ready" ? (
        <ReadyDialog quiz={quiz.data} isDaily={isDaily} onStart={begin} onCancel={() => router.back()} />
      ) : phase === "starting" ? (
        <Centered>
          <Equalizer playing />
          <p className="mt-4 text-sm text-muted">Setting up your quiz…</p>
        </Centered>
      ) : phase === "error" ? (
        <div className="mt-10">
          <ErrorState message={state.errorMessage ?? "Something went wrong."} />
          <Button variant="secondary" className="mt-4" onClick={() => router.push("/")}>
            Back to home
          </Button>
        </div>
      ) : phase === "finished" ? (
        <QuizResults quiz={quiz.data} state={state} />
      ) : (
        <QuizGameplay engine={engine} state={state} />
      )}

      <Dialog
        open={confirmLeave}
        title="Leave quiz?"
        message={isDaily ? "Today's Daily Challenge attempt is already used — leaving won't give it back." : "Your progress on this quiz will be lost."}
        confirmLabel="Leave"
        accent="var(--danger)"
        onConfirm={() => router.push(exitTo)}
        onCancel={() => setConfirmLeave(false)}
      />
    </div>
  );
}

function Centered({ children }: { children: React.ReactNode }) {
  return <div className="flex min-h-[60dvh] flex-col items-center justify-center px-4">{children}</div>;
}

/** Nothing (no session, no audio) starts until the player confirms. */
function ReadyDialog({ quiz, isDaily, onStart, onCancel }: { quiz: Quiz; isDaily: boolean; onStart: () => void; onCancel: () => void }) {
  const mode = GAME_MODES[quiz.game_mode];
  const Icon = isDaily ? CalendarDays : mode.icon;
  const chips = [
    { icon: mode.icon, label: mode.name },
    { icon: ListMusic, label: isEndless(quiz.game_mode) ? "Until you're out" : `${quiz.questions.length} songs` },
    { icon: Gauge, label: quiz.difficulty[0].toUpperCase() + quiz.difficulty.slice(1) },
  ];
  return (
    <Dialog
      open
      title="Ready to play?"
      message={isDaily ? "You get one attempt per day — leaving the quiz early still uses it." : mode.tagline}
      icon={<Icon className="size-5" />}
      accent={isDaily ? "var(--accent)" : mode.color}
      confirmLabel="Let's go"
      cancelLabel="Not yet"
      onConfirm={onStart}
      onCancel={onCancel}
    >
      <div className="flex flex-wrap justify-center gap-2">
        {chips.map(({ icon: ChipIcon, label }) => (
          <span key={label} className="inline-flex items-center gap-1.5 rounded-full border border-line bg-surface-2 px-3 py-1 text-xs font-medium text-fg">
            <ChipIcon className="size-3.5 text-muted" />
            {label}
          </span>
        ))}
      </div>
    </Dialog>
  );
}
