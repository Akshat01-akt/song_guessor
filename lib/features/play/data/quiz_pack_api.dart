import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../quiz/domain/models/quiz_models.dart';
import '../domain/models/quiz_pack.dart';

final quizPackApiProvider = Provider<QuizPackApi>((ref) => QuizPackApi(ref.watch(dioClientProvider).dio));

/// Packs with the player's own plays/best score on each. Invalidated when a
/// quiz finishes (see QuizPlayNotifier) and refetched per logged-in user.
final quizPacksProvider = FutureProvider<List<QuizPack>>((ref) {
  ref.watch(authNotifierProvider.select((auth) => auth.value?.id));
  return ref.watch(quizPackApiProvider).listPacks();
});

class QuizPackApi {
  QuizPackApi(this._dio);

  final Dio _dio;

  Future<List<QuizPack>> listPacks() async {
    final response = await _dio.get(ApiConstants.quizPacks);
    return (response.data as List).map((e) => QuizPack.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Generates a fresh quiz from the pack's song pool.
  Future<Quiz> createPackQuiz(String packId) async {
    final response = await _dio.post(ApiConstants.packQuizzes(packId));
    return Quiz.fromJson(response.data as Map<String, dynamic>);
  }
}
