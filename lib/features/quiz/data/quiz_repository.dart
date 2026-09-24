import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/models/music_catalog_models.dart';
import '../domain/models/quiz_models.dart';
import 'quiz_api.dart';

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => QuizRepository(ref.watch(quizApiProvider)),
);

class QuizRepository {
  QuizRepository(this._api);

  final QuizApi _api;

  Future<List<ArtistSearchResult>> searchArtists(String query) => _api.searchArtists(query);

  Future<List<Genre>> listGenres() => _api.listGenres();

  Future<ImportedPlaylist> importPlaylist(String url) => _api.importPlaylist(url);

  Future<Quiz> createQuiz({
    required QuizSourceType sourceType,
    required QuizDifficulty difficulty,
    GameMode gameMode = GameMode.classic,
    required int questionCount,
    List<String> providerArtistIds = const [],
    List<String> genreNames = const [],
    List<String> playlistIds = const [],
  }) => _api.createQuiz(
    sourceType: sourceType,
    difficulty: difficulty,
    gameMode: gameMode,
    questionCount: questionCount,
    providerArtistIds: providerArtistIds,
    genreNames: genreNames,
    playlistIds: playlistIds,
  );

  Future<QuizSession> startSession(String quizId) => _api.startSession(quizId);

  Future<AnswerResult> submitAnswer({
    required String sessionId,
    required String questionId,
    String? selectedSongId,
    int? responseTimeMs,
  }) => _api.submitAnswer(
    sessionId: sessionId,
    questionId: questionId,
    selectedSongId: selectedSongId,
    responseTimeMs: responseTimeMs,
  );

  Future<QuizSession> completeSession(String sessionId) => _api.completeSession(sessionId);
}
