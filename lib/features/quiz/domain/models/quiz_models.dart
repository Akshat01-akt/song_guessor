import 'package:freezed_annotation/freezed_annotation.dart';

part 'quiz_models.freezed.dart';
part 'quiz_models.g.dart';

/// Mirrors backend QuizSourceType/QuizDifficultyLiteral — member names are
/// sent/parsed as-is (they already match the backend's string values), so no
/// @JsonValue mapping is needed.
enum QuizSourceType { random, artist, genre, playlist, custom, pack, daily }

enum QuizDifficulty { easy, medium, hard, mixed }

/// How a quiz is played, independent of where its songs come from — mirrors
/// backend GameMode (docs/GAMEPLAY_MECHANICS.md §6).
enum GameMode {
  classic,
  speed,
  progressive,
  @JsonValue('artist_guess')
  artistGuess,
  @JsonValue('album_guess')
  albumGuess,
  streak,
  lives;

  /// Streak/lives run until the player is out rather than for a fixed count.
  bool get isEndless => this == streak || this == lives;

  /// Wire value, as the backend spells it.
  String get apiName => switch (this) {
    artistGuess => 'artist_guess',
    albumGuess => 'album_guess',
    _ => name,
  };
}

/// A guessable choice for a question — deliberately has no preview_url, see
/// backend app/schemas/quiz.py's QuizOptionPublic for why.
@freezed
abstract class QuizOption with _$QuizOption {
  const factory QuizOption({
    required String id,
    required String title,
    String? artistName,
    String? album,
    String? artworkUrl,
  }) = _QuizOption;

  factory QuizOption.fromJson(Map<String, dynamic> json) => _$QuizOptionFromJson(json);
}

@freezed
abstract class QuizQuestion with _$QuizQuestion {
  const factory QuizQuestion({
    required String id,
    required int position,
    required String clipPreviewUrl,
    required int clipStartOffsetMs,
    required List<QuizOption> options,
  }) = _QuizQuestion;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => _$QuizQuestionFromJson(json);
}

@freezed
abstract class Quiz with _$Quiz {
  const factory Quiz({
    required String id,
    String? name,
    required QuizSourceType sourceType,
    required QuizDifficulty difficulty,
    @Default(GameMode.classic) GameMode gameMode,
    required int questionCount,
    required List<QuizQuestion> questions,
  }) = _Quiz;

  factory Quiz.fromJson(Map<String, dynamic> json) => _$QuizFromJson(json);
}

@freezed
abstract class QuizSession with _$QuizSession {
  const factory QuizSession({
    required String id,
    required String quizId,
    required int score,
    required int correctAnswers,
    required int wrongAnswers,
    required int bestStreak,
    required DateTime startedAt,
    DateTime? completedAt,
  }) = _QuizSession;

  factory QuizSession.fromJson(Map<String, dynamic> json) => _$QuizSessionFromJson(json);
}

@freezed
abstract class AnswerResult with _$AnswerResult {
  const factory AnswerResult({
    required bool isCorrect,
    required String correctSongId,
    int? tier,
    required int pointsAwarded,
    required int currentStreak,
    required int sessionScore,

    /// Streak/lives only: the player is out, the session takes no more answers.
    @Default(false) bool gameOver,
  }) = _AnswerResult;

  factory AnswerResult.fromJson(Map<String, dynamic> json) => _$AnswerResultFromJson(json);
}
