import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../leaderboard/domain/models/leaderboard_models.dart';
import '../../../quiz/domain/models/quiz_models.dart';

part 'profile_models.freezed.dart';
part 'profile_models.g.dart';

/// Lifetime totals across the user's completed quizzes — backend
/// `GET /users/me/stats`.
@freezed
abstract class UserStats with _$UserStats {
  const factory UserStats({
    required int gamesPlayed,
    required int totalScore,
    required int correctAnswers,
    required int wrongAnswers,
    required double accuracy,
    required int bestStreak,
    required int dayStreak,

    /// All-time rank across every mode; null until the first completed quiz.
    int? globalRank,
    required int weeklyPoints,
    required TierInfo tier,

    /// Only modes with at least one completed quiz, most-played first.
    required List<ModeStats> modes,
  }) = _UserStats;

  factory UserStats.fromJson(Map<String, dynamic> json) => _$UserStatsFromJson(json);
}

/// The player's totals within one game mode.
@freezed
abstract class ModeStats with _$ModeStats {
  const factory ModeStats({
    required GameMode gameMode,
    required int gamesPlayed,
    required int totalScore,
    required int bestScore,
    required double accuracy,
  }) = _ModeStats;

  factory ModeStats.fromJson(Map<String, dynamic> json) => _$ModeStatsFromJson(json);
}

/// One completed quiz in the user's history — backend `GET /users/me/history`.
@freezed
abstract class QuizHistoryItem with _$QuizHistoryItem {
  const factory QuizHistoryItem({
    required String sessionId,
    String? quizName,
    required QuizSourceType sourceType,
    @Default(GameMode.classic) GameMode gameMode,
    required QuizDifficulty difficulty,
    required int score,
    required int correctAnswers,
    required int wrongAnswers,
    required int bestStreak,
    required DateTime completedAt,
  }) = _QuizHistoryItem;

  factory QuizHistoryItem.fromJson(Map<String, dynamic> json) => _$QuizHistoryItemFromJson(json);
}
