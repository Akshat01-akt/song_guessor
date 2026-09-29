"use client";

import { useQueryClient } from "@tanstack/react-query";
import { Users, WifiOff, X } from "lucide-react";
import { useParams, useRouter } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { Lobby } from "@/components/multiplayer/lobby";
import { MatchResults } from "@/components/multiplayer/match-results";
import { RoundView } from "@/components/multiplayer/round-view";
import { Button } from "@/components/ui/button";
import { Dialog, Equalizer } from "@/components/ui/dialog";
import { ErrorState } from "@/components/ui/misc";
import { useToast } from "@/components/ui/toast";
import { QUIZ_RESULT_KEYS } from "@/lib/queries";
import { canAnswer, responseTimeMs } from "@/lib/room/round-timing";
import { useNow } from "@/lib/room/use-now";
import { useRoom } from "@/lib/room/use-room";
import { useRoundAudio } from "@/lib/room/use-round-audio";

const TITLES: Record<string, string> = { lobby: "Lobby", starting: "Starting", finished: "Results" };

export default function RoomPage() {
  const { code } = useParams<{ code: string }>();
  const router = useRouter();
  const toast = useToast();
  const queryClient = useQueryClient();
  const { state, send, dispatch } = useRoom(code.toUpperCase());
  const room = state.room;
  const stage = room?.stage;
  const round = room?.round ?? null;
  const live = stage === "countdown" || stage === "playing";
  const audio = useRoundAudio(round, live);
  const now = useNow(live || stage === "reveal");
  const [soundAsked, setSoundAsked] = useState(false);
  const [confirmLeave, setConfirmLeave] = useState(false);

  useEffect(() => {
    if (state.notice) toast(state.notice.message);
  }, [state.notice, toast]);

  // A finished match changes stats, history and the leaderboards.
  useEffect(() => {
    if (stage === "finished") QUIZ_RESULT_KEYS.forEach((queryKey) => queryClient.invalidateQueries({ queryKey }));
  }, [stage, queryClient]);

  const answer = useCallback(
    (songId: string) => {
      const at = Date.now();
      if (!round || !canAnswer(round, at)) return;
      send({ type: "answer", question_id: round.question.id, selected_song_id: songId, response_time_ms: responseTimeMs(round, audio.startedAt, at) });
      dispatch({ type: "answered", songId });
    },
    [round, send, dispatch, audio.startedAt],
  );

  const leave = () => {
    send({ type: "leave" });
    router.push("/play");
  };
  const inGame = !!stage && stage !== "lobby" && stage !== "finished";

  if (state.fatal) {
    return (
      <Centered>
        <ErrorState message={state.fatal.message} />
        <Button variant="secondary" className="mt-4" onClick={() => router.push("/multiplayer")}>
          Back to multiplayer
        </Button>
      </Centered>
    );
  }

  if (!room) {
    return (
      <Centered>
        <Equalizer playing />
        <p className="mt-4 text-sm text-muted">Joining room {code.toUpperCase()}…</p>
      </Centered>
    );
  }

  return (
    <div className="mx-auto min-h-dvh max-w-2xl px-4 pb-16 pt-5">
      <header className="mb-6 flex items-center gap-3">
        <Button variant="ghost" size="icon" aria-label="Leave room" onClick={() => (inGame ? setConfirmLeave(true) : leave())}>
          <X className="size-5" />
        </Button>
        <span className="flex items-center gap-1.5 text-sm font-medium text-muted">
          <Users className="size-4" /> {room.kind === "quick" ? "1v1 Battle" : `Room ${room.code}`}
          {TITLES[room.stage] ? ` · ${TITLES[room.stage]}` : null}
        </span>
        {state.connection === "reconnecting" ? (
          <span className="ml-auto inline-flex items-center gap-1.5 rounded-full border border-line bg-surface px-3 py-1 text-xs text-muted">
            <WifiOff className="size-3.5" /> Reconnecting…
          </span>
        ) : null}
      </header>

      {room.stage === "lobby" ? (
        <Lobby room={room} send={send} />
      ) : room.stage === "starting" ? (
        <Centered>
          <Equalizer playing />
          <p className="mt-4 text-sm text-muted">Picking the songs…</p>
        </Centered>
      ) : room.stage === "finished" && room.gameOver ? (
        <MatchResults room={room} send={send} onLeave={leave} />
      ) : round ? (
        <RoundView room={room} round={round} now={now} audio={audio} onAnswer={answer} />
      ) : (
        <Centered>
          <Equalizer playing />
          <p className="mt-4 text-sm text-muted">Next song coming up…</p>
        </Centered>
      )}

      <Dialog
        open={!soundAsked}
        title="Play with sound?"
        message="Everyone hears the same clip at the same moment — turn sound on so you don't miss the start."
        confirmLabel="Turn sound on"
        cancelLabel="Not now"
        onConfirm={() => {
          audio.unlock();
          setSoundAsked(true);
        }}
        onCancel={() => setSoundAsked(true)}
      />
      <Dialog
        open={confirmLeave}
        title="Leave the game?"
        message="You'll keep the points you have, but it counts as a loss."
        confirmLabel="Leave"
        accent="var(--danger)"
        onConfirm={leave}
        onCancel={() => setConfirmLeave(false)}
      />
    </div>
  );
}

function Centered({ children }: { children: React.ReactNode }) {
  return <div className="flex min-h-[60dvh] flex-col items-center justify-center px-4 text-center">{children}</div>;
}
