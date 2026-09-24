import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../quiz/domain/models/quiz_models.dart';
import '../domain/models/leaderboard_models.dart';

final leaderboardApiProvider = Provider<LeaderboardApi>(
  (ref) => LeaderboardApi(ref.watch(dioClientProvider).dio),
);

/// One board per (period, game mode); a null mode means every mode combined.
/// Invalidated when a quiz finishes (see QuizPlayNotifier).
final leaderboardProvider =
    FutureProvider.family<LeaderboardPage, ({LeaderboardPeriod period, GameMode? mode})>((ref, query) {
      ref.watch(authNotifierProvider.select((auth) => auth.value?.id));
      return ref.watch(leaderboardApiProvider).getLeaderboard(period: query.period, mode: query.mode);
    });

class LeaderboardApi {
  LeaderboardApi(this._dio);

  final Dio _dio;

  static const _periodParam = {
    LeaderboardPeriod.allTime: 'all_time',
    LeaderboardPeriod.weekly: 'weekly',
    LeaderboardPeriod.monthly: 'monthly',
  };

  Future<LeaderboardPage> getLeaderboard({required LeaderboardPeriod period, GameMode? mode}) async {
    final response = await _dio.get(
      ApiConstants.leaderboards,
      queryParameters: {'period': _periodParam[period], 'mode': mode?.apiName ?? 'all'},
    );
    return LeaderboardPage.fromJson(response.data as Map<String, dynamic>);
  }
}
