"use client";

import clsx from "clsx";
import { Volume2 } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useEffect } from "react";
import { ClipStage, labelFor, OptionTile, Pill, type OptionStatus } from "@/components/quiz/gameplay";
import { Button } from "@/components/ui/button";
import { AnimatedNumber, Avatar } from "@/components/ui/misc";
import { formatNumber, GAME_MODES } from "@/lib/meta";
import type { LiveRound, RoomView } from "@/lib/room/room-state";
import { canAnswer, countdownSeconds, pointsNow, roundPhase, secondsLeft } from "@/lib/room/round-timing";
import { PlayerChips } from "./player-chips";

type Audio = { playing: boolean; blocked: boolean; unavailable: boolean; resume: () => void };

export function RoundView({ room, round, now, audio, onAnswer }: { room: RoomView; round: LiveRound; now: number; audio: Audio; onAnswer: (songId: string) => void }) {
  const phase = roundPhase(round, now);
  const result = round.result;
  const open = canAnswer(round, now);
  const me = room.players.find((p) => p.user_id === room.you);
  const correct = result ? round.question.options.find((o) => o.id === result.correctSongId) : undefined;
  const mine = result?.results.find((r) => r.user_id === room.you);

  // Web extra, as in solo play: 1-4 picks an option.
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.target instanceof HTMLInputElement) return;
      const option = round.question.options[Number(e.key) - 1];
      if (option) onAnswer(option.id);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, round.question, onAnswer]);

  return (
    <div>
      <div className="flex items-center justify-between gap-3">
        <Pill>
          Song {round.index + 1} <span className="text-muted">of {round.count}</span>
        </Pill>
        <Pill>
          <span className="text-muted">Score</span>
          <AnimatedNumber value={me?.score ?? 0} className="font-semibold text-fg" />
        </Pill>
      </div>

      <div className="mt-4">
        <PlayerChips players={room.players} you={room.you} hostId={room.hostId} showAnswered={!result} />
      </div>

      <TimerBar round={round} now={now} difficulty={room.settings.difficulty} revealed={!!result} />

      {phase === "countdown" ? (
        <Countdown seconds={countdownSeconds(round, now)} />
      ) : (
        <ClipStage playing={audio.playing && !result} revealed={!!result} audioUnavailable={audio.unavailable} color={GAME_MODES.classic.color} correct={correct} />
      )}

      {audio.blocked && phase === "playing" && !result ? (
        <div className="mt-4 flex justify-center">
          <Button variant="secondary" size="sm" onClick={audio.resume}>
            <Volume2 className="size-4" /> Tap to hear the clip
          </Button>
        </div>
      ) : null}

      <div className="mt-6 space-y-2.5">
        {round.question.options.map((option, i) => (
          <OptionTile
            key={option.id}
            index={i}
            label={labelFor("classic", option)}
            status={statusFor(round, option.id)}
            points={result && mine?.is_correct && option.id === result.correctSongId ? mine.points : null}
            disabled={!open}
            onClick={() => onAnswer(option.id)}
          />
        ))}
      </div>

      <p className="mt-4 text-center text-sm text-muted">{footer(round, phase, mine)}</p>

      {result ? <RoundStandings room={room} round={round} /> : null}
    </div>
  );
}

/** 3-2-1 in the clip card's place while everyone's clip loads. */
function Countdown({ seconds }: { seconds: number }) {
  return (
    <div className="relative mx-auto mt-8 grid aspect-square w-full max-w-[260px] place-items-center">
      <div className="grid size-[82%] place-items-center rounded-[2rem] border border-line bg-surface shadow-soft">
        <AnimatePresence mode="popLayout">
          <motion.span
            key={seconds}
            initial={{ scale: 1.6, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            exit={{ scale: 0.6, opacity: 0 }}
            transition={{ duration: 0.35, ease: [0.22, 1, 0.36, 1] }}
            className="font-display text-7xl text-primary"
          >
            {seconds}
          </motion.span>
        </AnimatePresence>
      </div>
    </div>
  );
}

function statusFor(round: LiveRound, optionId: string): OptionStatus {
  if (!round.result) return optionId === round.myAnswer ? "selected" : "default";
  if (optionId === round.result.correctSongId) return "correct";
  return optionId === round.myAnswer ? "wrong" : "default";
}

function footer(round: LiveRound, phase: string, mine?: { is_correct: boolean; points: number; selected_song_id: string | null }) {
  if (round.result) {
    if (!mine) return "Round over";
    if (mine.is_correct) return `Nice! +${mine.points} points`;
    return mine.selected_song_id ? "Not this time" : "No answer this round";
  }
  if (phase === "countdown") return "Get ready…";
  if (phase === "closed") return "Time's up — revealing…";
  return round.answered ? "Locked in — waiting for the others…" : "Pick the song — faster scores more";
}

function TimerBar({ round, now, difficulty, revealed }: { round: LiveRound; now: number; difficulty: RoomView["settings"]["difficulty"]; revealed: boolean }) {
  const phase = roundPhase(round, now);
  const total = round.closesAt - round.clipStartsAt;
  const fraction = phase === "countdown" ? 1 : Math.max(0, (round.closesAt - now) / total);
  const left = secondsLeft(round, now);
  const urgent = phase === "playing" && left <= 5 && !revealed;
  return (
    <div className="mt-5 flex items-center gap-3">
      <div className="h-1.5 flex-1 overflow-hidden rounded-full bg-surface-2">
        <div
          className="h-full rounded-full transition-[width] duration-200 ease-linear"
          style={{ width: `${revealed ? 0 : fraction * 100}%`, background: urgent ? "var(--danger)" : "var(--primary)" }}
        />
      </div>
      <span className={clsx("w-32 text-right text-xs tabular-nums", urgent ? "text-danger" : "text-muted")}>
        {revealed ? "Round over" : phase === "countdown" ? "Get ready" : phase === "playing" ? `${left}s · ${pointsNow(round, difficulty, now)} pts` : "Time's up"}
      </span>
    </div>
  );
}

function RoundStandings({ room, round }: { room: RoomView; round: LiveRound }) {
  const byUser = new Map(round.result!.results.map((r) => [r.user_id, r]));
  return (
    <ol className="mt-6 flex flex-col gap-2">
      {room.standings.map((s, i) => {
        const r = byUser.get(s.user_id);
        return (
          <motion.li key={s.user_id} layout className="flex items-center gap-3 rounded-2xl border border-line bg-surface px-4 py-2.5 text-sm shadow-soft">
            <span className="w-5 font-semibold tabular-nums text-muted">{i + 1}</span>
            <Avatar username={s.name} size={28} />
            <span className="min-w-0 flex-1 truncate text-fg">{s.user_id === room.you ? "You" : s.name}</span>
            {r ? (
              <span className={clsx("text-xs font-semibold", r.is_correct ? "text-success" : "text-muted")}>
                {r.is_correct ? `+${r.points}` : r.selected_song_id ? "Wrong" : "No answer"}
              </span>
            ) : null}
            <span className="w-14 text-right font-display font-semibold tabular-nums text-fg">{formatNumber(s.score)}</span>
          </motion.li>
        );
      })}
    </ol>
  );
}
