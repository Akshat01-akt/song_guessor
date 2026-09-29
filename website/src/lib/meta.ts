import {
  AudioLines,
  Award,
  CalendarDays,
  ChartNoAxesColumnIncreasing,
  Clapperboard,
  Crown,
  Disc3,
  FileText,
  Flame,
  Gem,
  Guitar,
  Headphones,
  Heart,
  Library,
  Link,
  Medal,
  Mic,
  MicVocal,
  Mountain,
  Music,
  PartyPopper,
  Piano,
  Radio,
  Rewind,
  Shuffle,
  Smile,
  Star,
  Swords,
  Trophy,
  Users,
  Zap,
  type LucideIcon,
} from "lucide-react";
import type { Difficulty, GameMode, QuizSourceType } from "./types";

// Names and rules match the app (game_mode_style.dart / quiz_source_style.dart);
// colours are the web's own muted palette.

type Meta = { name: string; tagline: string; icon: LucideIcon; color: string };

export const GAME_MODES: Record<GameMode, Meta> = {
  classic: { name: "Classic", tagline: "Unlock longer clips for fewer points", icon: Music, color: "#7d9a86" },
  speed: { name: "Speed Guess", tagline: "10 seconds — faster means more points", icon: Zap, color: "#c2a261" },
  progressive: {
    name: "Progressive Reveal",
    tagline: "Half a second, then more… guess early",
    icon: ChartNoAxesColumnIncreasing,
    color: "#7e93ad",
  },
  artist_guess: { name: "Guess the Artist", tagline: "Name who sings it", icon: Mic, color: "#a38bad" },
  album_guess: { name: "Guess the Album", tagline: "Which album is it from?", icon: Disc3, color: "#79a3a0" },
  streak: { name: "Streak", tagline: "One wrong answer ends it", icon: Flame, color: "#c27f64" },
  lives: { name: "Lives", tagline: "Three lives — how far can you go?", icon: Heart, color: "#b87c83" },
};

export const GAME_MODE_ORDER: GameMode[] = [
  "classic",
  "speed",
  "progressive",
  "artist_guess",
  "album_guess",
  "streak",
  "lives",
];

export const SOURCES: Record<QuizSourceType, Omit<Meta, "tagline"> & { tagline: string }> = {
  random: { name: "Quick Play", tagline: "A random mix of songs", icon: Shuffle, color: "#7d9a86" },
  artist: { name: "Artist Quiz", tagline: "How well do you know one artist?", icon: Mic, color: "#a38bad" },
  genre: { name: "Genre Quiz", tagline: "Pick a genre, guess its hits", icon: Headphones, color: "#7e93ad" },
  playlist: { name: "Playlist Quiz", tagline: "Paste a link and guess the songs", icon: Link, color: "#c2a261" },
  custom: { name: "Custom Quiz", tagline: "Build your own quiz", icon: Library, color: "#c2a261" },
  pack: { name: "Quiz Packs", tagline: "Curated, themed quizzes", icon: Library, color: "#c27f64" },
  daily: { name: "Daily Challenge", tagline: "One shared quiz for everyone today", icon: CalendarDays, color: "#b07a5b" },
};

/** The two live ways to play (spec: docs/superpowers/specs/2026-09-29-multiplayer-design.md). */
export const LIVE_MODES = {
  battle: { name: "1v1 Battle", tagline: "Same songs, head to head", icon: Swords, color: "#c27f64" },
  room: { name: "Multiplayer Room", tagline: "Play live with up to 8 friends", icon: Users, color: "#7e93ad" },
} satisfies Record<string, Meta>;

const MULTIPLAYER_BOARD = { name: "Multiplayer", icon: Users, color: LIVE_MODES.room.color };

export const DIFFICULTIES: { value: Difficulty; label: string; hint: string }[] = [
  { value: "easy", label: "Easy", hint: "From the start of the clip" },
  { value: "medium", label: "Medium", hint: "A few seconds in" },
  { value: "hard", label: "Hard", hint: "Deep cuts, near-miss options" },
  { value: "mixed", label: "Mixed", hint: "A bit of everything" },
];

export const TIERS: Record<string, { label: string; color: string; icon: LucideIcon }> = {
  bronze: { label: "Bronze", color: "#b08868", icon: Medal },
  silver: { label: "Silver", color: "#9ea5ab", icon: Medal },
  gold: { label: "Gold", color: "#c2a261", icon: Medal },
  platinum: { label: "Platinum", color: "#79a3a0", icon: Award },
  diamond: { label: "Diamond", color: "#7e93ad", icon: Gem },
  legend: { label: "Legend", color: "#a38bad", icon: Crown },
};

/** Backend quiz pack `icon` keys → icons (same keys the app maps). */
export const PACK_ICONS: Record<string, LucideIcon> = {
  retro: Radio,
  star: Star,
  movie: Clapperboard,
  guitar: Guitar,
  mic: MicVocal,
  heart: Heart,
  dance: PartyPopper,
  country: Mountain,
};

export const COMING_SOON: { name: string; tagline: string; icon: LucideIcon }[] = [
  { name: "Complete the Lyrics", tagline: "Fill in the missing words", icon: FileText },
  { name: "Emoji Song", tagline: "Decode the emoji clues", icon: Smile },
  { name: "Instrumental", tagline: "No vocals — just the music", icon: Piano },
  { name: "Reverse Song", tagline: "Can you guess it backwards?", icon: Rewind },
  { name: "Audio Round", tagline: "Only the drums, bass or vocals", icon: AudioLines },
  { name: "Tournament", tagline: "Qualify, advance, win", icon: Trophy },
];

/** Leaderboard/profile labels for any mode key (source or game mode). */
export function modeLabel(key: string): string {
  if (key === "all") return "All modes";
  if (key === "multiplayer") return MULTIPLAYER_BOARD.name;
  return GAME_MODES[key as GameMode]?.name ?? SOURCES[key as QuizSourceType]?.name ?? key;
}

export const formatNumber = (n: number) => n.toLocaleString("en-US");
export const formatPercent = (fraction: number) => `${Math.round(fraction * 100)}%`;

/** "just now", "5m ago", "3h ago", "2d ago", "3w ago" — same as the app's Formatters.timeAgo. */
export function timeAgo(iso: string, now = Date.now()): string {
  const seconds = Math.max(0, (now - new Date(iso).getTime()) / 1000);
  if (seconds < 60) return "just now";
  if (seconds < 3600) return `${Math.floor(seconds / 60)}m ago`;
  if (seconds < 86400) return `${Math.floor(seconds / 3600)}h ago`;
  if (seconds < 7 * 86400) return `${Math.floor(seconds / 86400)}d ago`;
  return `${Math.floor(seconds / (7 * 86400))}w ago`;
}

/** Share of players at or above `rank`: 3 of 200 → "1.5%", 20 of 80 → "25%" (as the app). */
export function topPercent(rank: number, total: number): string {
  const pct = (rank / total) * 100;
  return pct < 10 ? `${pct.toFixed(1).replace(".0", "")}%` : `${Math.round(pct)}%`;
}

/** Icon + colour for a stats/leaderboard mode key (game mode or song source). */
export function modeMeta(key: string): { icon: LucideIcon; color: string } {
  if (key === "multiplayer") return MULTIPLAYER_BOARD;
  const meta = GAME_MODES[key as GameMode] ?? SOURCES[key as QuizSourceType];
  return meta ?? { icon: Music, color: "#7d9a86" };
}

/** 1 → "1st", 12 → "12th", 22 → "22nd". */
export function ordinal(n: number): string {
  const suffixes = ["th", "st", "nd", "rd"];
  const v = n % 100;
  return n + (suffixes[(v - 20) % 10] ?? suffixes[v] ?? suffixes[0]);
}
