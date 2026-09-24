/// Base URLs and endpoint paths for the backend API. Every remote data
/// source should build its requests from these instead of string literals.
abstract final class ApiConstants {
  /// Local dev backend, reached over the USB cable: run
  /// `adb reverse tcp:8000 tcp:8000` after plugging the phone in, which
  /// forwards the phone's localhost:8000 to this machine. (The home router
  /// blocks phone-to-Mac traffic over Wi-Fi, so the Wi-Fi IP doesn't work.)
  /// The forward drops whenever the phone reconnects — run
  /// `tool/adb_reverse_watch.sh` to keep it restored automatically.
  /// Override per-environment via `--dart-define=API_BASE_URL=...`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static const String apiPrefix = '/api/v1';
  static const String apiUrl = '$baseUrl$apiPrefix';

  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String authPrefix = '/auth/';

  // Users
  static const String currentUser = '/users/me';
  static const String myStats = '/users/me/stats';
  static const String myHistory = '/users/me/history';

  // Catalog
  static const String artistSearch = '/artists/search';
  static const String genres = '/genres';
  static const String playlistImport = '/playlists/import';

  // Quizzes
  static const String quizzes = '/quizzes';
  static String quizSessions(String quizId) => '/quizzes/$quizId/sessions';
  static String sessionAnswers(String sessionId) =>
      '/quiz-sessions/$sessionId/answers';
  static String sessionComplete(String sessionId) =>
      '/quiz-sessions/$sessionId/complete';

  // Quiz packs
  static const String quizPacks = '/quiz-packs';
  static String packQuizzes(String packId) => '/quiz-packs/$packId/quizzes';

  // Leaderboards
  static const String leaderboards = '/leaderboards';

  // Daily Challenge
  static const String dailyChallenge = '/daily-challenge';
  static const String dailyChallengeQuiz = '/daily-challenge/quiz';
  static const String dailyChallengeLeaderboard = '/daily-challenge/leaderboard';
}
