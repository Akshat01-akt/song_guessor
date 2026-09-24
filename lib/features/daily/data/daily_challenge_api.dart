import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../leaderboard/domain/models/leaderboard_models.dart';
import '../../quiz/domain/models/quiz_models.dart';
import '../domain/models/daily_challenge.dart';

final dailyChallengeApiProvider = Provider<DailyChallengeApi>(
  (ref) => DailyChallengeApi(ref.watch(dioClientProvider).dio),
);

/// Invalidated when a quiz finishes (see QuizPlayNotifier) and when the
/// challenge resets at midnight UTC (see DailyChallengeScreen).
final dailyChallengeProvider = FutureProvider<DailyChallenge>((ref) {
  ref.watch(authNotifierProvider.select((auth) => auth.value?.id));
  return ref.watch(dailyChallengeApiProvider).getToday();
});

final dailyLeaderboardProvider = FutureProvider<LeaderboardPage>((ref) {
  ref.watch(authNotifierProvider.select((auth) => auth.value?.id));
  return ref.watch(dailyChallengeApiProvider).getLeaderboard();
});

class DailyChallengeApi {
  DailyChallengeApi(this._dio);

  final Dio _dio;

  Future<DailyChallenge> getToday() async {
    final response = await _dio.get(ApiConstants.dailyChallenge);
    return DailyChallenge.fromJson(response.data as Map<String, dynamic>);
  }

  /// Today's quiz — fails with a 409 once the player has started it.
  Future<Quiz> getQuiz() async {
    final response = await _dio.get(ApiConstants.dailyChallengeQuiz);
    return Quiz.fromJson(response.data as Map<String, dynamic>);
  }

  Future<LeaderboardPage> getLeaderboard() async {
    final response = await _dio.get(ApiConstants.dailyChallengeLeaderboard);
    return LeaderboardPage.fromJson(response.data as Map<String, dynamic>);
  }
}
