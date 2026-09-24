abstract final class AppConstants {
  static const String appName = 'SongGuessor';

  static const Duration networkTimeout = Duration(seconds: 15);
  static const Duration defaultClipDuration = Duration(seconds: 15);

  /// How long the player has to guess each song before it's revealed.
  static const Duration guessTimeLimit = Duration(seconds: 60);
  static const int defaultQuestionCount = 10;
}
