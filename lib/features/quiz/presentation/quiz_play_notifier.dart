import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../daily/data/daily_challenge_api.dart';
import '../../leaderboard/data/leaderboard_api.dart';
import '../../play/data/quiz_pack_api.dart';
import '../../profile/data/profile_api.dart';
import '../data/quiz_repository.dart';
import '../domain/checkpoint_scoring.dart';
import '../domain/models/quiz_models.dart';
import 'quiz_play_state.dart';

/// Drives one quiz play-through: starts the session, plays each question's
/// clip up to the selected level and pauses there, lets the player replay it
/// as often as they like or unlock a longer level, submits answers (or an
/// automatic miss once the guess clock runs out), and advances to the next
/// question or finishes the session — early, if a streak/lives game is over.
///
/// Game-mode differences (levels and guess clock come from
/// [CheckpointScoring.levelsFor]/[CheckpointScoring.guessLimitFor]):
/// speed scores the real guess time; progressive steps up to the next
/// micro-clip on its own shortly after each one finishes.
class QuizPlayNotifier extends Notifier<QuizPlayState> {
  QuizPlayNotifier(this._quiz);

  final Quiz _quiz;

  late final AudioPlayer _player;
  Timer? _ticker;
  DateTime? _questionStartedAt;

  /// Progressive only: when the current stage finished playing.
  DateTime? _levelEndedAt;
  static const _progressiveStagePause = Duration(seconds: 2);
  static const _progressiveFinalWindow = Duration(seconds: 5);

  GameMode get _mode => _quiz.gameMode;

  @override
  QuizPlayState build() {
    _player = AudioPlayer();
    ref.onDispose(() {
      _ticker?.cancel();
      _player.dispose();
    });
    return QuizPlayState(phase: QuizPhase.ready, quiz: _quiz);
  }

  /// Called once the player confirms the "Ready?" dialog — only then is the
  /// session created (which uses a Daily Challenge attempt) and audio played.
  Future<void> begin() async {
    if (state.phase != QuizPhase.ready) return;
    state = state.copyWith(phase: QuizPhase.starting);
    try {
      final session = await ref.read(quizRepositoryProvider).startSession(_quiz.id);
      state = state.copyWith(session: session);
      await _playCurrentClip();
    } catch (e) {
      state = state.copyWith(phase: QuizPhase.error, errorMessage: mapErrorToMessage(e));
    }
  }

  Duration get _clipStart => Duration(milliseconds: state.currentQuestion.clipStartOffsetMs);

  Future<void> _playCurrentClip() async {
    _ticker?.cancel();
    final question = state.currentQuestion;
    state = state.copyWith(
      phase: QuizPhase.playing,
      elapsedMs: 0,
      levelIndex: 0,
      clipPositionMs: 0,
      isClipPlaying: false,
      clearSelectedOptionId: true,
      clearLastResult: true,
      audioUnavailable: false,
    );
    _questionStartedAt = DateTime.now();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());

    try {
      await _player.setUrl(question.clipPreviewUrl);
      await _restartClip();
      // Speed scores real guess time — start the clock when the audio does,
      // not before the clip loaded.
      if (_mode == GameMode.speed) _questionStartedAt = DateTime.now();
    } catch (_) {
      // Clip failed to load — keep the timer/question running so the player
      // can still guess from the options; just flag it in the UI.
      state = state.copyWith(audioUnavailable: true);
    }
  }

  /// Plays the current level from the start of the clip.
  Future<void> _restartClip() async {
    _levelEndedAt = null;
    await _player.seek(_clipStart);
    state = state.copyWith(clipPositionMs: 0, isClipPlaying: true);
    // Not awaited — just_audio's play() only completes once playback pauses.
    unawaited(_player.play());
  }

  void _tick() {
    if (state.phase != QuizPhase.playing) return;
    final now = DateTime.now();
    final elapsed = now.difference(_questionStartedAt!).inMilliseconds;
    if (elapsed >= CheckpointScoring.guessLimitFor(_mode).inMilliseconds) {
      _ticker?.cancel();
      unawaited(selectOption(null));
      return;
    }

    if (_mode == GameMode.progressive && _levelEndedAt != null) {
      final sinceEnd = now.difference(_levelEndedAt!);
      final isLastLevel = state.levelIndex == state.levels.length - 1;
      if (!isLastLevel && sinceEnd >= _progressiveStagePause) {
        unawaited(selectLevel(state.levelIndex + 1));
        return;
      }
      if (isLastLevel && sinceEnd >= _progressiveFinalWindow) {
        _ticker?.cancel();
        unawaited(selectOption(null));
        return;
      }
    }

    var clipPositionMs = state.clipPositionMs;
    var isClipPlaying = _player.playing;
    if (isClipPlaying) {
      clipPositionMs = (_player.position - _clipStart).inMilliseconds;
      final reachedEnd =
          clipPositionMs >= state.clipLengthMs ||
          _player.processingState == ProcessingState.completed;
      if (reachedEnd) {
        // Stop at the level's length and rewind, so the next play replays
        // the same window from the start.
        unawaited(_player.pause().then((_) => _player.seek(_clipStart)));
        clipPositionMs = state.clipLengthMs;
        isClipPlaying = false;
        _levelEndedAt = now;
      }
    }
    state = state.copyWith(
      elapsedMs: elapsed,
      clipPositionMs: clipPositionMs.clamp(0, state.clipLengthMs),
      isClipPlaying: isClipPlaying,
    );
  }

  /// Pauses, or plays the current level — resuming mid-clip, or replaying
  /// from the start once the level has finished. Unlimited replays.
  Future<void> togglePlayback() async {
    if (state.phase != QuizPhase.playing || state.audioUnavailable) return;
    if (_player.playing) {
      state = state.copyWith(isClipPlaying: false);
      await _player.pause();
    } else if (state.clipPositionMs >= state.clipLengthMs) {
      await _restartClip();
    } else {
      state = state.copyWith(isClipPlaying: true);
      unawaited(_player.play());
    }
  }

  /// Unlocks a longer clip level and plays it from the start. Levels only
  /// go up — points are based on the longest clip heard, so going back to
  /// a shorter one after hearing more would inflate the score.
  Future<void> selectLevel(int levelIndex) async {
    if (state.phase != QuizPhase.playing || levelIndex <= state.levelIndex) return;
    state = state.copyWith(levelIndex: levelIndex);
    if (!state.audioUnavailable) await _restartClip();
  }

  /// [songId] is null for an automatic miss (no guess within the time limit).
  Future<void> selectOption(String? songId) async {
    if (state.phase != QuizPhase.playing) return;
    final guessTimeMs = DateTime.now().difference(_questionStartedAt!).inMilliseconds;
    _ticker?.cancel();
    await _player.stop();
    state = state.copyWith(
      phase: QuizPhase.locked,
      selectedOptionId: songId,
      isClipPlaying: false,
    );

    try {
      final result = await ref
          .read(quizRepositoryProvider)
          .submitAnswer(
            sessionId: state.session!.id,
            questionId: state.currentQuestion.id,
            selectedSongId: songId,
            // Speed: real guess time. Otherwise the level's clip length —
            // the backend maps either to the mode's checkpoint tier.
            responseTimeMs: _mode == GameMode.speed
                ? guessTimeMs
                : state.clipLengthMs,
          );
      state = state.copyWith(
        lastResult: result,
        score: result.sessionScore,
        streak: result.currentStreak,
        wrongCount: result.isCorrect ? state.wrongCount : state.wrongCount + 1,
        gameOver: result.gameOver,
      );
    } catch (e) {
      state = state.copyWith(phase: QuizPhase.error, errorMessage: mapErrorToMessage(e));
      return;
    }

    // Longer pause on a timeout so there's time to read the revealed answer.
    await Future<void>.delayed(Duration(milliseconds: songId == null ? 2500 : 1400));
    if (state.phase != QuizPhase.locked) return; // disposed/errored during the reveal pause
    await _advance();
  }

  Future<void> _advance() async {
    if (state.isLastQuestion || state.gameOver) {
      try {
        final finalSession = await ref
            .read(quizRepositoryProvider)
            .completeSession(state.session!.id);
        state = state.copyWith(phase: QuizPhase.finished, session: finalSession);
        ref.invalidate(userStatsProvider);
        ref.invalidate(quizHistoryProvider);
        ref.invalidate(leaderboardProvider);
        ref.invalidate(quizPacksProvider);
        ref.invalidate(dailyChallengeProvider);
        ref.invalidate(dailyLeaderboardProvider);
      } catch (e) {
        state = state.copyWith(phase: QuizPhase.error, errorMessage: mapErrorToMessage(e));
      }
      return;
    }
    state = state.copyWith(questionIndex: state.questionIndex + 1);
    await _playCurrentClip();
  }
}

final quizPlayNotifierProvider = NotifierProvider.family<QuizPlayNotifier, QuizPlayState, Quiz>(
  QuizPlayNotifier.new,
  isAutoDispose: true,
);
