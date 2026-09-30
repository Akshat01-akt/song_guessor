import { api } from "./api";
import type {
  AnswerResult,
  ArtistSearchResult,
  DailyChallenge,
  Genre,
  Leaderboard,
  LeaderboardMode,
  LeaderboardPeriod,
  Playlist,
  Quiz,
  QuizCreateRequest,
  QuizHistoryItem,
  QuizPack,
  QuizSession,
  RoomPreview,
  RoomSettings,
  TokenPair,
  User,
  UserStats,
} from "./types";

// One function per backend endpoint — see docs/API_REFERENCE.md.

export const authApi = {
  login: (email: string, password: string) =>
    api<TokenPair>("/auth/login", { method: "POST", body: { email, password } }),
  register: (username: string, email: string, password: string) =>
    api<TokenPair>("/auth/register", { method: "POST", body: { username, email, password } }),
  logout: (refresh_token: string) => api<void>("/auth/logout", { method: "POST", body: { refresh_token } }),
  forgotPassword: (email: string) => api<void>("/auth/forgot-password", { method: "POST", body: { email } }),
  resetPassword: (email: string, otp: string, new_password: string) =>
    api<void>("/auth/reset-password", { method: "POST", body: { email, otp, new_password } }),
};

export const userApi = {
  me: () => api<User>("/users/me"),
  stats: () => api<UserStats>("/users/me/stats"),
  history: () => api<QuizHistoryItem[]>("/users/me/history"),
};

export const catalogApi = {
  searchArtists: (q: string) => api<ArtistSearchResult[]>("/artists/search", { query: { q, limit: 8 } }),
  genres: () => api<Genre[]>("/genres"),
  importPlaylist: (url: string) => api<Playlist>("/playlists/import", { method: "POST", body: { url } }),
};

export const quizApi = {
  create: (req: QuizCreateRequest) => api<Quiz>("/quizzes", { method: "POST", body: req }),
  get: (id: string) => api<Quiz>(`/quizzes/${id}`),
  startSession: (quizId: string) => api<QuizSession>(`/quizzes/${quizId}/sessions`, { method: "POST" }),
  submitAnswer: (sessionId: string, questionId: string, selectedSongId: string | null, responseTimeMs: number) =>
    api<AnswerResult>(`/quiz-sessions/${sessionId}/answers`, {
      method: "POST",
      body: { question_id: questionId, selected_song_id: selectedSongId, response_time_ms: responseTimeMs },
    }),
  complete: (sessionId: string) => api<QuizSession>(`/quiz-sessions/${sessionId}/complete`, { method: "POST" }),
  packs: () => api<QuizPack[]>("/quiz-packs"),
  createPackQuiz: (packId: string) => api<Quiz>(`/quiz-packs/${packId}/quizzes`, { method: "POST" }),
};

export const leaderboardApi = {
  get: (period: LeaderboardPeriod, mode: LeaderboardMode) =>
    api<Leaderboard>("/leaderboards", { query: { period, mode, limit: 50 } }),
};

export const dailyApi = {
  status: () => api<DailyChallenge>("/daily-challenge"),
  quiz: () => api<Quiz>("/daily-challenge/quiz"),
  leaderboard: () => api<Leaderboard>("/daily-challenge/leaderboard", { query: { limit: 50 } }),
};

export const roomApi = {
  create: (settings: RoomSettings, maxPlayers: number) =>
    api<{ code: string }>("/rooms", { method: "POST", body: { settings, max_players: maxPlayers } }),
  preview: (code: string) => api<RoomPreview>(`/rooms/${encodeURIComponent(code)}`),
};
