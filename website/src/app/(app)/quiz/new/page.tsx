"use client";

import { useQuery } from "@tanstack/react-query";
import clsx from "clsx";
import { Check, LoaderCircle, Minus, Plus, Search, X } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { Button } from "@/components/ui/button";
import { Card, IconTile } from "@/components/ui/card";
import { ErrorState, PageHeader, Skeleton } from "@/components/ui/misc";
import { useToast } from "@/components/ui/toast";
import { errorText } from "@/lib/api";
import { catalogApi, quizApi, roomApi } from "@/lib/endpoints";
import { DIFFICULTIES, GAME_MODES, SOURCES } from "@/lib/meta";
import { useLaunchQuiz, usePacks } from "@/lib/queries";
import { isEndless } from "@/lib/scoring";
import type { ArtistSearchResult, Difficulty, GameMode, Genre, Playlist, QuizPack, QuizSourceType } from "@/lib/types";

type Source = Extract<QuizSourceType, "random" | "artist" | "genre" | "playlist" | "pack">;
const COUNT_MIN = 5;
const COUNT_STEP = 5;

export default function NewQuizPage() {
  return (
    <Suspense fallback={<Skeleton className="h-96" />}>
      <QuizConfig />
    </Suspense>
  );
}

function QuizConfig() {
  const params = useSearchParams();
  // ?room=2 (challenge a friend) or ?room=8 (multiplayer room): the same steps create a live room.
  const roomSize = params.get("room");
  const forRoom = roomSize === "2" || roomSize === "8";
  const router = useRouter();
  const toast = useToast();
  const [creating, setCreating] = useState(false);
  const [pack, setPack] = useState<QuizPack | null>(null);
  const countMax = forRoom ? 20 : 30;
  const mode: GameMode = forRoom ? "classic" : (params.get("mode") as GameMode) in GAME_MODES ? (params.get("mode") as GameMode) : "classic";
  // A single artist can't make a Guess the Artist quiz (same rule as the app).
  const sources: Source[] = [
    "random",
    ...(mode === "artist_guess" ? [] : (["artist"] as Source[])),
    "genre",
    "playlist",
    ...(forRoom ? (["pack"] as Source[]) : []),
  ];
  const requested = params.get("source") as Source;

  const [source, setSource] = useState<Source>(sources.includes(requested) ? requested : "random");
  const [difficulty, setDifficulty] = useState<Difficulty>("medium");
  const [count, setCount] = useState(10);
  const [artist, setArtist] = useState<ArtistSearchResult | null>(null);
  const [genre, setGenre] = useState<Genre | null>(null);
  const [playlist, setPlaylist] = useState<Playlist | null>(null);
  const { launch, busy, overlay } = useLaunchQuiz();

  const header = forRoom
    ? { title: roomSize === "2" ? "Challenge a friend" : "Create a room", subtitle: "Pick the songs — everyone plays the same quiz live." }
    : mode === "classic"
      ? { title: source === "random" ? "Random Quiz" : SOURCES[source].name, subtitle: SOURCES[source].tagline }
      : { title: GAME_MODES[mode].name, subtitle: GAME_MODES[mode].tagline };

  const ready = { random: true, artist: !!artist, genre: !!genre, playlist: !!playlist, pack: !!pack }[source];

  const start = () =>
    launch(() =>
      quizApi.create({
        source_type: source,
        difficulty,
        game_mode: mode,
        question_count: count,
        provider_artist_ids: source === "artist" && artist ? [artist.provider_artist_id] : [],
        genre_names: source === "genre" && genre ? [genre.name] : [],
        playlist_ids: source === "playlist" && playlist ? [playlist.id] : [],
      }),
    );

  async function createRoom() {
    setCreating(true);
    try {
      const { code } = await roomApi.create(
        {
          source_type: source,
          difficulty,
          question_count: count,
          provider_artist_ids: source === "artist" && artist ? [artist.provider_artist_id] : [],
          genre_names: source === "genre" && genre ? [genre.name] : [],
          playlist_ids: source === "playlist" && playlist ? [playlist.id] : [],
          pack_id: source === "pack" && pack ? pack.id : null,
        },
        Number(roomSize),
      );
      router.push(`/room/${code}`);
    } catch (err) {
      toast(errorText(err));
      setCreating(false);
    }
  }

  return (
    <div className="max-w-2xl">
      {overlay}
      <PageHeader title={header.title} subtitle={header.subtitle} />

      <Step title="Song source">
        <div className="flex flex-wrap gap-2">
          {sources.map((s) => {
            const meta = SOURCES[s];
            const Icon = meta.icon;
            const active = s === source;
            return (
              <button
                key={s}
                onClick={() => setSource(s)}
                className={clsx(
                  "relative inline-flex items-center gap-2 rounded-full border px-4 py-2 text-sm transition-colors",
                  active ? "border-transparent text-primary-fg" : "border-line bg-surface text-muted hover:text-fg",
                )}
              >
                {active ? (
                  <motion.span layoutId="source-pill" className="absolute inset-0 rounded-full bg-primary" transition={{ type: "spring", stiffness: 420, damping: 34 }} />
                ) : null}
                <Icon className="relative size-4" />
                <span className="relative">{s === "random" ? "Random" : s === "pack" ? "Pack" : meta.name.split(" ")[0]}</span>
              </button>
            );
          })}
        </div>
        <AnimatePresence mode="wait">
          <motion.div
            key={source}
            initial={{ opacity: 0, y: 6 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -4 }}
            transition={{ duration: 0.2 }}
            className="mt-4"
          >
            {source === "random" ? (
              <Card className="text-sm text-muted">No setup needed — just pick a difficulty and question count below.</Card>
            ) : source === "artist" ? (
              <ArtistPicker selected={artist} onSelect={setArtist} />
            ) : source === "genre" ? (
              <GenrePicker selected={genre} onSelect={setGenre} />
            ) : source === "pack" ? (
              <PackPicker selected={pack} onSelect={setPack} />
            ) : (
              <PlaylistPicker imported={playlist} onImport={setPlaylist} />
            )}
          </motion.div>
        </AnimatePresence>
      </Step>

      {/* A pack sets its own difficulty and length. */}
      {source === "pack" ? null : (
        <Step title="Difficulty">
          <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
            {DIFFICULTIES.map((d) => (
              <button
                key={d.value}
                onClick={() => setDifficulty(d.value)}
                className={clsx(
                  "rounded-xl border p-3 text-left transition-colors",
                  d.value === difficulty ? "border-primary bg-[color-mix(in_srgb,var(--primary)_10%,var(--surface))]" : "border-line bg-surface hover:bg-surface-2",
                )}
              >
                <span className="block text-sm font-medium text-fg">{d.label}</span>
                <span className="block text-xs text-muted">{d.hint}</span>
              </button>
            ))}
          </div>
        </Step>
      )}

      {/* Streak/lives run until the player is out — no count to pick. */}
      {isEndless(mode) || source === "pack" ? null : (
        <Step title="Questions">
          <div className="inline-flex items-center gap-4 rounded-xl border border-line bg-surface p-1.5">
            <Button variant="ghost" size="icon-sm" aria-label="Fewer questions" disabled={count <= COUNT_MIN} onClick={() => setCount(count - COUNT_STEP)}>
              <Minus className="size-4" />
            </Button>
            <motion.span key={count} initial={{ opacity: 0, y: -6 }} animate={{ opacity: 1, y: 0 }} className="w-28 text-center text-sm font-medium tabular-nums text-fg">
              {count} questions
            </motion.span>
            <Button variant="ghost" size="icon-sm" aria-label="More questions" disabled={count >= countMax} onClick={() => setCount(count + COUNT_STEP)}>
              <Plus className="size-4" />
            </Button>
          </div>
        </Step>
      )}

      <Button className="mt-10 w-full sm:w-auto sm:px-10" disabled={!ready} loading={busy || creating} onClick={forRoom ? createRoom : start}>
        {forRoom ? "Create room" : "Start quiz"}
      </Button>
    </div>
  );
}

function PackPicker({ selected, onSelect }: { selected: QuizPack | null; onSelect: (p: QuizPack) => void }) {
  const packs = usePacks();
  if (packs.isPending) return <Skeleton className="h-28" />;
  if (packs.isError) return <ErrorState message="Couldn't load quiz packs right now." onRetry={() => packs.refetch()} />;
  return (
    <div className="flex flex-wrap gap-2">
      {packs.data.map((p) => (
        <button
          key={p.id}
          onClick={() => onSelect(p)}
          className={clsx(
            "rounded-full border px-4 py-2 text-sm transition-colors",
            selected?.id === p.id ? "border-primary bg-primary text-primary-fg" : "border-line bg-surface text-muted hover:text-fg",
          )}
        >
          {p.title} · {p.question_count} songs
        </button>
      ))}
    </div>
  );
}

function Step({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="mt-8">
      <h2 className="mb-3 text-sm font-semibold text-fg">{title}</h2>
      {children}
    </section>
  );
}

function SelectedCard({ title, subtitle, onClear }: { title: string; subtitle?: string | null; onClear: () => void }) {
  return (
    <motion.div initial={{ scale: 0.98, opacity: 0 }} animate={{ scale: 1, opacity: 1 }}>
      <Card className="flex items-center gap-4 border-primary">
        <IconTile color="var(--primary)" size="sm">
          <Check className="size-4" />
        </IconTile>
        <span className="flex-1">
          <span className="block font-medium text-fg">{title}</span>
          {subtitle ? <span className="block text-sm text-muted">{subtitle}</span> : null}
        </span>
        <Button variant="ghost" size="icon-sm" aria-label="Clear" onClick={onClear}>
          <X className="size-4" />
        </Button>
      </Card>
    </motion.div>
  );
}

function ArtistPicker({ selected, onSelect }: { selected: ArtistSearchResult | null; onSelect: (a: ArtistSearchResult | null) => void }) {
  const [query, setQuery] = useState("");
  const [debounced, setDebounced] = useState("");

  useEffect(() => {
    const t = setTimeout(() => setDebounced(query.trim()), 350);
    return () => clearTimeout(t);
  }, [query]);

  const results = useQuery({
    queryKey: ["artists", debounced],
    queryFn: () => catalogApi.searchArtists(debounced),
    enabled: debounced.length >= 2,
  });

  if (selected) return <SelectedCard title={selected.name} subtitle={selected.genre} onClear={() => onSelect(null)} />;

  return (
    <div>
      <div className="relative">
        <Search className="pointer-events-none absolute left-3.5 top-1/2 size-4 -translate-y-1/2 text-muted" />
        <input
          autoFocus
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          placeholder="Search an artist, e.g. Coldplay"
          aria-label="Search an artist"
          className="h-11 w-full rounded-xl border border-line bg-surface pl-10 pr-10 text-sm text-fg outline-none focus:border-primary"
        />
        {results.isFetching ? <LoaderCircle className="absolute right-3.5 top-1/2 size-4 -translate-y-1/2 animate-spin text-muted" /> : null}
      </div>
      {results.isError ? <div className="mt-3"><ErrorState message={errorText(results.error)} /></div> : null}
      <ul className="mt-2 space-y-1.5">
        <AnimatePresence initial={false}>
          {debounced.length >= 2 &&
            results.data?.map((a, i) => (
              <motion.li key={a.provider_artist_id} initial={{ opacity: 0, x: -6 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: i * 0.03 }}>
                <button onClick={() => onSelect(a)} className="flex w-full items-center gap-3 rounded-xl border border-line bg-surface px-3.5 py-2.5 text-left transition-colors hover:bg-surface-2">
                  <span className="grid size-8 place-items-center rounded-full bg-surface-2 text-xs font-semibold text-muted">{a.name[0]}</span>
                  <span>
                    <span className="block text-sm font-medium text-fg">{a.name}</span>
                    {a.genre ? <span className="block text-xs text-muted">{a.genre}</span> : null}
                  </span>
                </button>
              </motion.li>
            ))}
        </AnimatePresence>
      </ul>
      {debounced.length >= 2 && results.data?.length === 0 ? <p className="mt-3 text-sm text-muted">No artists found.</p> : null}
    </div>
  );
}

function GenrePicker({ selected, onSelect }: { selected: Genre | null; onSelect: (g: Genre) => void }) {
  const genres = useQuery({ queryKey: ["genres"], queryFn: catalogApi.genres, staleTime: Infinity });
  if (genres.isPending) return <Skeleton className="h-28" />;
  if (genres.isError) return <ErrorState message="Couldn't load genres right now." onRetry={() => genres.refetch()} />;
  return (
    <div className="flex flex-wrap gap-2">
      {genres.data.map((g, i) => (
        <motion.button
          key={g.name}
          initial={{ opacity: 0, scale: 0.95 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ delay: i * 0.02 }}
          onClick={() => onSelect(g)}
          className={clsx(
            "rounded-full border px-4 py-2 text-sm transition-colors",
            selected?.name === g.name ? "border-primary bg-primary text-primary-fg" : "border-line bg-surface text-muted hover:text-fg",
          )}
        >
          {g.name}
        </motion.button>
      ))}
    </div>
  );
}

function PlaylistPicker({ imported, onImport }: { imported: Playlist | null; onImport: (p: Playlist | null) => void }) {
  const toast = useToast();
  const [url, setUrl] = useState("");
  const [loading, setLoading] = useState(false);

  if (imported) return <SelectedCard title={imported.name} subtitle={`${imported.songs.length} songs imported`} onClear={() => onImport(null)} />;

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    try {
      new URL(url.trim());
    } catch {
      return toast("Enter a valid playlist URL.");
    }
    setLoading(true);
    try {
      onImport(await catalogApi.importPlaylist(url.trim()));
    } catch (err) {
      toast(errorText(err));
    } finally {
      setLoading(false);
    }
  }

  return (
    <form onSubmit={submit} className="flex flex-col gap-2 sm:flex-row">
      <input
        value={url}
        onChange={(e) => setUrl(e.target.value)}
        placeholder="Paste a Deezer playlist URL"
        aria-label="Playlist link"
        className="h-11 flex-1 rounded-xl border border-line bg-surface px-3.5 text-sm text-fg outline-none focus:border-primary"
      />
      <Button type="submit" variant="secondary" loading={loading}>
        Import playlist
      </Button>
    </form>
  );
}
