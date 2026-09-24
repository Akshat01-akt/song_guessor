import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../domain/models/profile_models.dart';

final profileApiProvider = Provider<ProfileApi>((ref) => ProfileApi(ref.watch(dioClientProvider).dio));

/// Lifetime stats for the Profile tab and the home-screen day streak.
/// Invalidated when a quiz finishes (see QuizPlayNotifier) so both refresh,
/// and refetched when a different user logs in.
final userStatsProvider = FutureProvider<UserStats>((ref) {
  ref.watch(authNotifierProvider.select((auth) => auth.value?.id));
  return ref.watch(profileApiProvider).getStats();
});

/// Most recent completed quizzes, newest first.
final quizHistoryProvider = FutureProvider<List<QuizHistoryItem>>((ref) {
  ref.watch(authNotifierProvider.select((auth) => auth.value?.id));
  return ref.watch(profileApiProvider).getHistory();
});

class ProfileApi {
  ProfileApi(this._dio);

  final Dio _dio;

  Future<UserStats> getStats() async {
    final response = await _dio.get(ApiConstants.myStats);
    return UserStats.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<QuizHistoryItem>> getHistory({int limit = 20}) async {
    final response = await _dio.get(ApiConstants.myHistory, queryParameters: {'limit': limit});
    return (response.data as List)
        .map((e) => QuizHistoryItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
