import 'models/quiz_models.dart';

/// Client-side mirror of the checkpoint tiers in docs/GAMEPLAY_MECHANICS.md
/// and backend app/services/quiz_service.py — used only to drive the live
/// "points if you guess now" readout during playback. The backend always
/// recomputes the real score on submit; this never needs to be exact, just
/// close enough to not visibly disagree with the reveal.
abstract final class CheckpointScoring {
  static const List<int> checkpointsMs = [3000, 5000, 7000, 9000, 12000, 15000];
  static const List<double> tierMultipliers = [1.00, 0.85, 0.70, 0.55, 0.40, 0.25];
  static const Map<String, int> basePoints = {'easy': 100, 'medium': 150, 'hard': 250};
  static const Map<String, int> clipOffsetMs = {'easy': 0, 'medium': 5000, 'hard': 12000};

  /// Clip lengths the player can unlock, shortest first. Level N scores as
  /// tier N — the answer is submitted with that level's length as its
  /// response time, so the backend's tier table applies unchanged.
  static const List<int> clipLevelsMs = [3000, 5000, 7000, 9000, 12000];

  /// Mirrors backend quiz_service.MODE_TIERS — modes not listed use the
  /// classic [checkpointsMs]/[tierMultipliers].
  static const Map<GameMode, (List<int>, List<double>)> modeTiers = {
    GameMode.speed: ([2000, 4000, 6000, 8000, 10000], [1.50, 1.25, 1.00, 0.75, 0.50]),
    GameMode.progressive: ([500, 1000, 2000, 4000, 8000], [3.00, 2.50, 2.00, 1.50, 1.00]),
  };

  /// Mirrors backend STREAK_MILESTONE_BONUS (streak mode only).
  static const Map<int, int> streakMilestoneBonus = {3: 50, 5: 100, 10: 250, 20: 500};

  /// Clip levels the player moves through in [mode]. Speed has a single
  /// level: the clip just plays until the guess clock runs out.
  static List<int> levelsFor(GameMode mode) => switch (mode) {
    GameMode.speed => const [10000],
    GameMode.progressive => modeTiers[GameMode.progressive]!.$1,
    _ => clipLevelsMs,
  };

  /// How long the player has to guess before an automatic miss.
  static Duration guessLimitFor(GameMode mode) =>
      mode == GameMode.speed ? const Duration(seconds: 10) : const Duration(seconds: 60);

  /// 1-based tier, or null past the mode's last checkpoint (missed).
  static int? tierForElapsed(int elapsedMs, [GameMode mode = GameMode.classic]) {
    final checkpoints = modeTiers[mode]?.$1 ?? checkpointsMs;
    for (var i = 0; i < checkpoints.length; i++) {
      if (elapsedMs <= checkpoints[i]) return i + 1;
    }
    return null;
  }

  static double streakMultiplier(int streak) {
    if (streak >= 10) return 2.0;
    if (streak >= 5) return 1.5;
    if (streak >= 3) return 1.2;
    if (streak >= 2) return 1.1;
    return 1.0;
  }

  /// A "mixed" quiz picks a difficulty per question server-side; the clip
  /// offset it assigned reveals which one was chosen, the same way the
  /// backend reverse-maps it for scoring.
  static String effectiveDifficulty(QuizDifficultyName quizDifficulty, int clipStartOffsetMs) {
    if (quizDifficulty != 'mixed') return quizDifficulty;
    for (final entry in clipOffsetMs.entries) {
      if (entry.value == clipStartOffsetMs) return entry.key;
    }
    return 'medium';
  }

  static int previewPoints({
    required QuizDifficultyName difficulty,
    required int clipStartOffsetMs,
    required int elapsedMs,
    required int currentStreak,
    GameMode gameMode = GameMode.classic,
  }) {
    final tier = tierForElapsed(elapsedMs, gameMode);
    if (tier == null) return 0;
    final resolvedDifficulty = effectiveDifficulty(difficulty, clipStartOffsetMs);
    final base = basePoints[resolvedDifficulty] ?? basePoints['medium']!;
    final multipliers = modeTiers[gameMode]?.$2 ?? tierMultipliers;
    final tierPoints = (base * multipliers[tier - 1]).round();
    final bonus = gameMode == GameMode.streak ? (streakMilestoneBonus[currentStreak + 1] ?? 0) : 0;
    return (tierPoints * streakMultiplier(currentStreak)).round() + bonus;
  }
}

/// Lowercase difficulty name as the backend sends it (`easy`/`medium`/`hard`/`mixed`).
typedef QuizDifficultyName = String;
