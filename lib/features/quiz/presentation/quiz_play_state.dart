import '../domain/checkpoint_scoring.dart';
import '../domain/models/quiz_models.dart';

enum QuizPhase { ready, starting, playing, locked, finished, error }

/// Immutable state for one quiz play-through. `lastResult` only reflects the
/// just-answered question (cleared when advancing) and drives the tile
/// reveal; `score`/`streak` persist across questions.
///
/// `elapsedMs` is the guess clock (up to the 60s limit); `clipPositionMs`
/// is how far into the current clip level playback is.
class QuizPlayState {
  const QuizPlayState({
    required this.phase,
    required this.quiz,
    this.session,
    this.questionIndex = 0,
    this.elapsedMs = 0,
    this.levelIndex = 0,
    this.clipPositionMs = 0,
    this.isClipPlaying = false,
    this.score = 0,
    this.streak = 0,
    this.wrongCount = 0,
    this.gameOver = false,
    this.selectedOptionId,
    this.lastResult,
    this.audioUnavailable = false,
    this.errorMessage,
  });

  final QuizPhase phase;
  final Quiz quiz;
  final QuizSession? session;
  final int questionIndex;
  final int elapsedMs;
  final int levelIndex;
  final int clipPositionMs;
  final bool isClipPlaying;
  final int score;
  final int streak;

  /// Wrong answers + misses so far — drives the lives display.
  final int wrongCount;

  /// Streak/lives: the backend reported the player is out.
  final bool gameOver;
  final String? selectedOptionId;
  final AnswerResult? lastResult;
  final bool audioUnavailable;
  final String? errorMessage;

  QuizQuestion get currentQuestion => quiz.questions[questionIndex];
  bool get isLastQuestion => questionIndex == quiz.questions.length - 1;
  List<int> get levels => CheckpointScoring.levelsFor(quiz.gameMode);
  int get clipLengthMs => levels[levelIndex];

  /// Locked with no selection means the guess clock ran out.
  bool get timedOut => phase == QuizPhase.locked && selectedOptionId == null;

  QuizPlayState copyWith({
    QuizPhase? phase,
    QuizSession? session,
    int? questionIndex,
    int? elapsedMs,
    int? levelIndex,
    int? clipPositionMs,
    bool? isClipPlaying,
    int? score,
    int? streak,
    int? wrongCount,
    bool? gameOver,
    String? selectedOptionId,
    bool clearSelectedOptionId = false,
    AnswerResult? lastResult,
    bool clearLastResult = false,
    bool? audioUnavailable,
    String? errorMessage,
  }) {
    return QuizPlayState(
      phase: phase ?? this.phase,
      quiz: quiz,
      session: session ?? this.session,
      questionIndex: questionIndex ?? this.questionIndex,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      levelIndex: levelIndex ?? this.levelIndex,
      clipPositionMs: clipPositionMs ?? this.clipPositionMs,
      isClipPlaying: isClipPlaying ?? this.isClipPlaying,
      score: score ?? this.score,
      streak: streak ?? this.streak,
      wrongCount: wrongCount ?? this.wrongCount,
      gameOver: gameOver ?? this.gameOver,
      selectedOptionId: clearSelectedOptionId ? null : (selectedOptionId ?? this.selectedOptionId),
      lastResult: clearLastResult ? null : (lastResult ?? this.lastResult),
      audioUnavailable: audioUnavailable ?? this.audioUnavailable,
      errorMessage: errorMessage,
    );
  }
}
