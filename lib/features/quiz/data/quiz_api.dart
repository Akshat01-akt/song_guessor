import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../domain/models/music_catalog_models.dart';
import '../domain/models/quiz_models.dart';

final quizApiProvider = Provider<QuizApi>((ref) => QuizApi(ref.watch(dioClientProvider).dio));

class QuizApi {
  QuizApi(this._dio);

  final Dio _dio;

  Future<List<ArtistSearchResult>> searchArtists(String query) async {
    final response = await _dio.get(ApiConstants.artistSearch, queryParameters: {'q': query});
    return (response.data as List)
        .map((e) => ArtistSearchResult.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Genre>> listGenres() async {
    final response = await _dio.get(ApiConstants.genres);
    return (response.data as List).map((e) => Genre.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ImportedPlaylist> importPlaylist(String url) async {
    final response = await _dio.post(ApiConstants.playlistImport, data: {'url': url});
    return ImportedPlaylist.fromJson(response.data as Map<String, dynamic>);
  }

  Future<Quiz> createQuiz({
    required QuizSourceType sourceType,
    required QuizDifficulty difficulty,
    GameMode gameMode = GameMode.classic,
    required int questionCount,
    List<String> providerArtistIds = const [],
    List<String> genreNames = const [],
    List<String> playlistIds = const [],
  }) async {
    final response = await _dio.post(
      ApiConstants.quizzes,
      data: {
        'source_type': sourceType.name,
        'difficulty': difficulty.name,
        'game_mode': gameMode.apiName,
        'question_count': questionCount,
        'provider_artist_ids': providerArtistIds,
        'genre_names': genreNames,
        'playlist_ids': playlistIds,
      },
    );
    return Quiz.fromJson(response.data as Map<String, dynamic>);
  }

  Future<QuizSession> startSession(String quizId) async {
    final response = await _dio.post(ApiConstants.quizSessions(quizId));
    return QuizSession.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AnswerResult> submitAnswer({
    required String sessionId,
    required String questionId,
    String? selectedSongId,
    int? responseTimeMs,
  }) async {
    final response = await _dio.post(
      ApiConstants.sessionAnswers(sessionId),
      data: {
        'question_id': questionId,
        'selected_song_id': selectedSongId,
        'response_time_ms': responseTimeMs,
      },
    );
    return AnswerResult.fromJson(response.data as Map<String, dynamic>);
  }

  Future<QuizSession> completeSession(String sessionId) async {
    final response = await _dio.post(ApiConstants.sessionComplete(sessionId));
    return QuizSession.fromJson(response.data as Map<String, dynamic>);
  }
}
