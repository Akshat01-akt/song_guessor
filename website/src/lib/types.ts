// Mirrors backend/app/schemas/* — keep in sync with docs/API_REFERENCE.md.

export type GameMode =
  | "classic"
  | "speed"
  | "progressive"
  | "artist_guess"
  | "album_guess"
  | "streak"
  | "lives";

export type QuizSourceType = "random" | "artist" | "genre" | "playlist" | "custom" | "pack" | "daily";
export type Difficulty = "easy" | "medium" | "hard" | "mixed";
export type LeaderboardPeriod = "all_time" | "monthly" | "weekly";
export type LeaderboardMode = "all" | QuizSourceType | GameMode | "multiplayer";

export interface TokenPair {
  access_token: string;
  refresh_token: string;
  token_type: string;
}

export interface User {
  id: string;
  username: string;
  email: string;
  avatar_url: string | null;
  created_at: string;
}

export interface TierInfo {
  name: string;
  min_points: number;
  next_name: string | null;
  next_min_points: number | null;
}

export interface ModeStats {
  game_mode: string;
  games_played: number;
  total_score: number;
  best_score: number;
  accuracy: number;
}

export interface MultiplayerStats {
  games: number;
  wins: number;
  losses: number;
  draws: number;
  win_rate: number;
}

export interface UserStats {
  games_played: number;
  total_score: number;
  correct_answers: number;
  wrong_answers: number;
  accuracy: number;
  best_streak: number;
  day_streak: number;
  global_rank: number | null;
  weekly_points: number;
  tier: TierInfo;
  modes: ModeStats[];
  multiplayer: MultiplayerStats;
}

export interface MatchTag {
  placement: number | null;
  player_count: number;
}

export interface QuizHistoryItem {
  session_id: string;
  quiz_name: string | null;
  source_type: QuizSourceType;
  game_mode: GameMode;
  difficulty: Difficulty;
  score: number;
  correct_answers: number;
  wrong_answers: number;
  best_streak: number;
  completed_at: string;
  /** Set for multiplayer games. */
  match: MatchTag | null;
}

export interface QuizOption {
  id: string;
  title: string;
  artist_name: string | null;
  album: string | null;
  artwork_url: string | null;
}

export interface QuizQuestion {
  id: string;
  position: number;
  clip_preview_url: string;
  clip_start_offset_ms: number;
  options: QuizOption[];
}

export interface Quiz {
  id: string;
  name: string | null;
  source_type: QuizSourceType;
  difficulty: Difficulty;
  game_mode: GameMode;
  question_count: number;
  questions: QuizQuestion[];
}

export interface QuizCreateRequest {
  source_type: QuizSourceType;
  difficulty: Difficulty;
  game_mode?: GameMode;
  question_count?: number;
  provider_artist_ids?: string[];
  genre_names?: string[];
  playlist_ids?: string[];
}

export interface QuizSession {
  id: string;
  quiz_id: string;
  score: number;
  correct_answers: number;
  wrong_answers: number;
  best_streak: number;
  started_at: string;
  completed_at: string | null;
}

export interface AnswerResult {
  is_correct: boolean;
  correct_song_id: string;
  tier: number | null;
  points_awarded: number;
  current_streak: number;
  session_score: number;
  game_over: boolean;
}

export interface ArtistSearchResult {
  provider: string;
  provider_artist_id: string;
  name: string;
  image_url: string | null;
  genre: string | null;
}

export interface Genre {
  name: string;
  image_url: string | null;
}

export interface Song {
  id: string;
  title: string;
  artist_name: string | null;
  album: string | null;
  genre: string | null;
  artwork_url: string | null;
  preview_url: string | null;
}

export interface Playlist {
  id: string;
  name: string;
  image_url: string | null;
  songs: Song[];
}

export interface QuizPack {
  id: string;
  title: string;
  difficulty: Difficulty;
  question_count: number;
  icon: string;
  accent_color: string;
  times_played: number;
  best_score: number | null;
}

export interface LeaderboardEntry {
  rank: number;
  user_id: string;
  username: string;
  avatar_url: string | null;
  points: number;
  tier: string;
}

export interface Leaderboard {
  mode: string;
  period: string;
  total_players: number;
  entries: LeaderboardEntry[];
  my_rank: number | null;
  my_points: number;
  my_tier: string;
}

export interface DailyChallenge {
  challenge_date: string;
  quiz_id: string;
  question_count: number;
  difficulty: Difficulty;
  resets_at: string;
  status: "available" | "in_progress" | "completed";
  my_score: number | null;
  my_rank: number | null;
  total_players: number;
  daily_streak: number;
  streak_bonus: number;
}

// --- Multiplayer — docs/API_REFERENCE.md "Multiplayer" ---

export type RoomSourceType = "random" | "artist" | "genre" | "playlist" | "pack";
export type RoomKind = "private" | "quick";
export type RoomStage = "lobby" | "starting" | "countdown" | "playing" | "reveal" | "finished";

export interface RoomSettings {
  source_type: RoomSourceType;
  difficulty: Difficulty;
  question_count: number;
  provider_artist_ids?: string[];
  genre_names?: string[];
  playlist_ids?: string[];
  pack_id?: string | null;
}

export interface RoomPlayer {
  user_id: string;
  name: string;
  connected: boolean;
  left: boolean;
  answered: boolean;
  score: number;
}

export interface RoomRound {
  index: number;
  count: number;
  question: QuizQuestion;
  starts_in_ms: number;
  ms_left: number;
  answer_window_ms: number;
  answered: boolean;
  your_answer: string | null;
}

export interface Standing {
  user_id: string;
  name: string;
  score: number;
}

export interface FinalStanding extends Standing {
  correct: number;
  best_streak: number;
  placement: number;
  result: "win" | "loss" | "draw";
}

export interface RoundPlayerResult {
  user_id: string;
  selected_song_id: string | null;
  is_correct: boolean;
  tier: number | null;
  points: number;
  total: number;
}

export interface GameOverMessage {
  type: "game_over";
  match_id: string;
  reason: "completed" | "opponent_left" | "not_enough_players";
  standings: FinalStanding[];
}

export type ServerMessage =
  | {
      type: "room_state";
      code: string;
      kind: RoomKind;
      host_id: string;
      max_players: number;
      settings: RoomSettings;
      stage: RoomStage;
      you: string;
      players: RoomPlayer[];
      round: RoomRound | null;
      game_over: GameOverMessage | null;
    }
  | { type: "player_joined"; player: RoomPlayer }
  | { type: "player_left"; user_id: string; temporary: boolean }
  | { type: "host_changed"; host_id: string }
  | { type: "settings_changed"; settings: RoomSettings }
  | { type: "game_starting"; question_count: number | null }
  | { type: "round_start"; index: number; count: number; question: QuizQuestion; starts_in_ms: number; answer_window_ms: number }
  | { type: "player_answered"; user_id: string }
  | { type: "round_result"; index: number; correct_song_id: string; results: RoundPlayerResult[]; standings: Standing[] }
  | GameOverMessage
  | { type: "error"; code: string; message: string };

export type ClientMessage =
  | { type: "update_settings"; settings: RoomSettings }
  | { type: "start" }
  | { type: "answer"; question_id: string; selected_song_id: string | null; response_time_ms: number }
  | { type: "play_again" }
  | { type: "leave" };

export type QuickMatchMessage =
  | { type: "queued" }
  | { type: "matched"; room_code: string; opponent: { id: string; name: string } }
  | { type: "error"; code: string; message: string };

export interface RoomPreview {
  exists: boolean;
  kind: RoomKind | null;
  player_count: number;
  max_players: number | null;
  settings: RoomSettings | null;
  stage: RoomStage | null;
  joinable: boolean;
}
