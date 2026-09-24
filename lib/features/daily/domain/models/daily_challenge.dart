import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../quiz/domain/models/quiz_models.dart';

part 'daily_challenge.freezed.dart';
part 'daily_challenge.g.dart';

enum DailyChallengeStatus {
  available,

  /// Started but not finished — the one attempt is used up.
  @JsonValue('in_progress')
  inProgress,
  completed,
}

/// Today's shared quiz and the player's standing on it — backend
/// `GET /daily-challenge`.
@freezed
abstract class DailyChallenge with _$DailyChallenge {
  const factory DailyChallenge({
    required DateTime challengeDate,
    required String quizId,
    required int questionCount,
    required QuizDifficulty difficulty,

    /// Next UTC midnight, when a new challenge replaces this one.
    required DateTime resetsAt,
    required DailyChallengeStatus status,

    /// Completed only; includes the streak bonus.
    int? myScore,
    int? myRank,
    required int totalPlayers,

    /// Days in a row — through today once completed, otherwise the run that
    /// playing today would extend.
    required int dailyStreak,

    /// Completed: the bonus in [myScore]. Otherwise: what playing now earns.
    required int streakBonus,
  }) = _DailyChallenge;

  factory DailyChallenge.fromJson(Map<String, dynamic> json) => _$DailyChallengeFromJson(json);
}
