import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/checkpoint_scoring.dart';
import '../domain/models/quiz_models.dart';
import 'game_mode_style.dart';
import 'quiz_play_notifier.dart';
import 'quiz_play_state.dart';

/// The gameplay loop: plays each question's clip up to the chosen level,
/// shows the level picker and guess countdown, and reveals correct/wrong on
/// a guess or timeout. Business logic (timing,
/// scoring readout, session/answer calls) lives in [QuizPlayNotifier] —
/// this widget only renders state and forwards taps.
class QuizPlayScreen extends ConsumerStatefulWidget {
  const QuizPlayScreen({super.key, required this.quiz});

  final Quiz quiz;

  @override
  ConsumerState<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends ConsumerState<QuizPlayScreen> {
  Quiz get quiz => widget.quiz;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _askReady());
  }

  /// Nothing starts (no session, no audio) until the player confirms.
  Future<void> _askReady() async {
    final mode = quiz.gameMode;
    final isDaily = quiz.sourceType == QuizSourceType.daily;
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Ready to play?',
      message: isDaily
          ? 'You get one attempt per day — leaving the quiz early still uses it.'
          : mode.tagline,
      icon: isDaily ? Icons.today_rounded : mode.icon,
      accentColor: isDaily ? AppColors.scoreGold : mode.color,
      confirmLabel: "Let's go",
      cancelLabel: 'Not yet',
      barrierDismissible: false,
      content: _ReadyDetails(quiz: quiz),
    );
    if (!mounted) return;
    if (confirmed) {
      ref.read(quizPlayNotifierProvider(quiz).notifier).begin();
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(quizPlayNotifierProvider(quiz));
    final notifier = ref.read(quizPlayNotifierProvider(quiz).notifier);
    final canLeaveFreely =
        state.phase == QuizPhase.ready ||
        state.phase == QuizPhase.starting ||
        state.phase == QuizPhase.finished ||
        state.phase == QuizPhase.error;

    return PopScope(
      canPop: canLeaveFreely,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || canLeaveFreely) return;
        final confirmed = await showAppConfirmDialog(
          context,
          title: 'Leave quiz?',
          message: quiz.sourceType == QuizSourceType.daily
              ? "Leaving still uses today's one Daily Challenge attempt."
              : 'Your progress on this quiz will be lost.',
          confirmLabel: 'Leave',
          isDestructive: true,
        );
        if (confirmed && context.mounted) context.pop();
      },
      child: Scaffold(
        appBar: state.phase == QuizPhase.finished
            ? null
            : AppBar(
                title: Text(
                  state.phase == QuizPhase.ready || state.phase == QuizPhase.starting
                      ? 'Get ready'
                      : quiz.gameMode.isEndless
                      ? 'Question ${state.questionIndex + 1}'
                      : 'Question ${state.questionIndex + 1} of ${quiz.questionCount}',
                ),
              ),
        body: MusicBackground(
          variant: MusicBackdrop.quiz,
          child: SafeArea(
            child: switch (state.phase) {
              QuizPhase.ready => const SizedBox.shrink(),
              QuizPhase.starting => AppLoader.fullScreen(message: 'Setting up your quiz...'),
              QuizPhase.error => AppErrorState(
                message: state.errorMessage ?? 'Something went wrong.',
                onRetry: () => context.pop(),
                retryLabel: 'Back',
              ),
              QuizPhase.finished => _QuizResultsView(
                quiz: quiz,
                session: state.session!,
                gameOver: state.gameOver,
              ),
              QuizPhase.playing || QuizPhase.locked => _QuizGameplayView(
                quiz: quiz,
                state: state,
                onSelect: notifier.selectOption,
                onTogglePlayback: notifier.togglePlayback,
                onSelectLevel: notifier.selectLevel,
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _QuizGameplayView extends StatelessWidget {
  const _QuizGameplayView({
    required this.quiz,
    required this.state,
    required this.onSelect,
    required this.onTogglePlayback,
    required this.onSelectLevel,
  });

  final Quiz quiz;
  final QuizPlayState state;
  final void Function(String?) onSelect;
  final VoidCallback onTogglePlayback;
  final void Function(int) onSelectLevel;

  @override
  Widget build(BuildContext context) {
    final question = state.currentQuestion;
    final correctOption = state.lastResult == null
        ? null
        : question.options.firstWhere(
            (o) => o.id == state.lastResult!.correctSongId,
            orElse: () => question.options.first,
          );

    return ListView(
      key: ValueKey(question.id),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.xxl,
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _StreakPill(streak: state.streak),
            if (quiz.gameMode == GameMode.lives) _LivesPill(livesLeft: _maxLives - state.wrongCount),
            _ScorePill(score: state.score),
          ],
        ).animate().fadeIn(duration: 250.ms).slideY(begin: -0.15, end: 0, curve: Curves.easeOut),
        const SizedBox(height: AppSpacing.md),
        _GuessTimer(
          elapsedMs: state.elapsedMs,
          limitMs: CheckpointScoring.guessLimitFor(quiz.gameMode).inMilliseconds,
          isLocked: state.phase == QuizPhase.locked,
        ),
        const SizedBox(height: AppSpacing.lg),
        _ClipStage(
          isRevealed: state.lastResult != null,
          isPlaying: state.isClipPlaying,
          audioUnavailable: state.audioUnavailable,
          revealedTitle: correctOption?.title,
          revealedArtist: correctOption?.artistName,
          revealedArtworkUrl: correctOption?.artworkUrl,
        ).animate().fadeIn(duration: 350.ms).scaleXY(begin: 0.94, end: 1, curve: Curves.easeOutBack),
        const SizedBox(height: AppSpacing.lg),
        PlayerBar(
          isPlaying: state.isClipPlaying,
          position: Duration(milliseconds: state.clipPositionMs),
          duration: Duration(milliseconds: state.clipLengthMs),
          onPlayPause: onTogglePlayback,
        ),
        // Speed has a single level — nothing to pick.
        if (state.levels.length > 1) ...[
          const SizedBox(height: AppSpacing.lg),
          _ClipLevelSelector(
            levels: state.levels,
            levelIndex: state.levelIndex,
            streak: state.streak,
            gameMode: quiz.gameMode,
            difficulty: quiz.difficulty.name,
            clipStartOffsetMs: question.clipStartOffsetMs,
            isLocked: state.phase == QuizPhase.locked,
            timedOut: state.timedOut,
            onSelectLevel: onSelectLevel,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        for (final (i, option) in question.options.indexed) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child:
                SongOptionTile(
                      label: _labelFor(option),
                      state: _stateFor(option.id),
                      onTap: state.phase == QuizPhase.playing ? () => onSelect(option.id) : null,
                    )
                    .animate()
                    .fadeIn(delay: (80 * i).ms, duration: 280.ms)
                    .slideX(begin: 0.06, end: 0, curve: Curves.easeOut),
          ),
        ],
      ],
    );
  }

  static const _maxLives = 3; // mirrors backend MAX_WRONG_ANSWERS['lives']

  /// What the player is guessing: the artist, the album, or the song.
  String _labelFor(QuizOption option) => switch (quiz.gameMode) {
    GameMode.artistGuess => option.artistName ?? option.title,
    GameMode.albumGuess => option.album ?? option.title,
    _ => option.artistName == null ? option.title : '${option.title} — ${option.artistName}',
  };

  SongOptionState _stateFor(String optionId) {
    final result = state.lastResult;
    if (result == null) {
      return optionId == state.selectedOptionId
          ? SongOptionState.selected
          : SongOptionState.defaultState;
    }
    if (optionId == result.correctSongId) return SongOptionState.correct;
    if (optionId == state.selectedOptionId) return SongOptionState.wrong;
    return SongOptionState.defaultState;
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final active = streak > 0;
    final color = active ? AppColors.streakFlame : context.colors.textDisabled;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.14) : context.colors.surfaceElevated,
        borderRadius: AppRadius.fullRadius,
        border: Border.all(color: active ? color.withValues(alpha: 0.4) : context.colors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department, size: 18, color: color)
              .animate(
                key: ValueKey(active),
                onPlay: active ? (c) => c.repeat(reverse: true) : null,
              )
              .scaleXY(begin: 1, end: 1.1, duration: 900.ms, curve: Curves.easeInOut),
          const SizedBox(width: 6),
          Text(
            '$streak streak',
            style: AppTypography.label.copyWith(color: active ? color : context.colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _LivesPill extends StatelessWidget {
  const _LivesPill({required this.livesLeft});

  final int livesLeft;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _QuizGameplayView._maxLives; i++)
          Icon(
            i < livesLeft ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 20,
            color: i < livesLeft ? AppColors.error : context.colors.textDisabled,
          ),
      ],
    );
  }
}

class _ScorePill extends StatelessWidget {
  const _ScorePill({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.scoreGold.withValues(alpha: 0.14),
        borderRadius: AppRadius.fullRadius,
        border: Border.all(color: AppColors.scoreGold.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.stars_rounded, size: 18, color: AppColors.scoreGold),
          const SizedBox(width: 6),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: score),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOut,
            builder: (context, value, _) => Text(
              Formatters.score(value),
              style: AppTypography.label.copyWith(color: AppColors.scoreGold),
            ),
          ),
        ],
      ),
    );
  }
}

/// Center stage: a pulsing "mystery" visual while the clip plays (showing
/// artwork here would give the answer away), swapped for the correct song's
/// artwork/title once the question is revealed.
class _ClipStage extends StatelessWidget {
  const _ClipStage({
    required this.isRevealed,
    required this.isPlaying,
    required this.audioUnavailable,
    this.revealedTitle,
    this.revealedArtist,
    this.revealedArtworkUrl,
  });

  final bool isRevealed;
  final bool isPlaying;
  final bool audioUnavailable;
  final String? revealedTitle;
  final String? revealedArtist;
  final String? revealedArtworkUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 190,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgRadius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryVariant],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      // Cross-fade into the revealed song instead of swapping instantly.
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(animation), child: child),
        ),
        child: isRevealed
          ? _RevealedSong(
              key: const ValueKey('revealed'),
              title: revealedTitle,
              artist: revealedArtist,
              artworkUrl: revealedArtworkUrl,
            )
          : Stack(
              key: const ValueKey('hidden'),
              alignment: Alignment.center,
              children: [
                // Soft concentric glow rings behind the equalizer — reads as
                // "audio is radiating outward" rather than a static icon.
                if (!audioUnavailable && isPlaying) ...[
                  _GlowRing(size: 210, opacity: 0.10),
                  _GlowRing(size: 150, opacity: 0.16),
                ],
                Center(
                  child: audioUnavailable
                      ? const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.music_off, color: Colors.black, size: 32),
                            SizedBox(height: AppSpacing.xs),
                            Text(
                              "Clip unavailable — guess from memory",
                              style: TextStyle(color: Colors.black87),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        )
                      : Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.12),
                          ),
                          child: const EqualizerBars(color: Colors.black, height: 48, barCount: 5),
                        ),
                ),
              ],
            ),
      ),
    );
  }
}

/// A single pulsing ring used behind the equalizer while a clip is playing.
class _GlowRing extends StatelessWidget {
  const _GlowRing({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
          height: size,
          width: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: opacity),
          ),
        )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scaleXY(begin: 0.9, end: 1.08, duration: 1400.ms, curve: Curves.easeInOut);
  }
}

class _RevealedSong extends StatelessWidget {
  const _RevealedSong({super.key, this.title, this.artist, this.artworkUrl});

  final String? title;
  final String? artist;
  final String? artworkUrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (artworkUrl != null)
          CachedNetworkImage(
            imageUrl: artworkUrl!,
            width: 180,
            height: 180,
            fit: BoxFit.cover,
            placeholder: (context, url) => const ShimmerPlaceholder(height: 180, width: 180),
            errorWidget: (context, url, error) => const SizedBox(width: 180, height: 180),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title ?? 'Unknown title',
                  style: AppTypography.title.copyWith(color: Colors.black, fontWeight: FontWeight.w800),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (artist != null) ...[
                  const SizedBox(height: 2),
                  Text(artist!, style: AppTypography.bodyMedium.copyWith(color: Colors.black87)),
                ],
              ],
            ),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 250.ms).slideX(begin: 0.05, end: 0, curve: Curves.easeOut);
  }
}

/// Countdown for guessing the current song — turns amber, then red, as
/// time runs low (the last third / sixth of the limit).
class _GuessTimer extends StatelessWidget {
  const _GuessTimer({required this.elapsedMs, required this.limitMs, required this.isLocked});

  final int elapsedMs;
  final int limitMs;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final remainingMs = (limitMs - elapsedMs).clamp(0, limitMs);
    final secondsLeft = (remainingMs / 1000).ceil();
    final color = remainingMs <= limitMs / 6
        ? AppColors.error
        : remainingMs <= limitMs / 3
        ? AppColors.warning
        : AppColors.primary;

    return Row(
      children: [
        Icon(Icons.timer_outlined, size: 18, color: color),
        const SizedBox(width: AppSpacing.xs),
        SizedBox(
          width: 64,
          child: Text(
            isLocked ? 'Done' : '${secondsLeft}s left',
            style: AppTypography.timer.copyWith(fontSize: 13, color: color),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: remainingMs / limitMs,
              minHeight: 6,
              backgroundColor: context.colors.divider,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}

/// Clip-length levels (3/5/7/9/12s, or 0.5-8s in progressive) with the
/// points each is worth. The current level is highlighted; longer ones can
/// be tapped to hear more of the song for fewer points. Shorter ones are
/// dimmed — levels only go up.
class _ClipLevelSelector extends StatelessWidget {
  const _ClipLevelSelector({
    required this.levels,
    required this.levelIndex,
    required this.streak,
    required this.gameMode,
    required this.difficulty,
    required this.clipStartOffsetMs,
    required this.isLocked,
    required this.timedOut,
    required this.onSelectLevel,
  });

  final List<int> levels;
  final int levelIndex;
  final int streak;
  final GameMode gameMode;
  final String difficulty;
  final int clipStartOffsetMs;
  final bool isLocked;
  final bool timedOut;
  final void Function(int) onSelectLevel;

  int _pointsFor(int index) => CheckpointScoring.previewPoints(
    difficulty: difficulty,
    clipStartOffsetMs: clipStartOffsetMs,
    elapsedMs: levels[index],
    currentStreak: streak,
    gameMode: gameMode,
  );

  @override
  Widget build(BuildContext context) {
    final isProgressive = gameMode == GameMode.progressive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < levels.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _LevelChip(
                  lengthMs: levels[i],
                  level: i + 1,
                  points: _pointsFor(i),
                  isCurrent: i == levelIndex,
                  isPassed: i < levelIndex,
                  onTap: !isLocked && i > levelIndex ? () => onSelectLevel(i) : null,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            timedOut
                ? "Time's up! Here's the answer"
                : isLocked
                ? 'Locked in'
                : '${isProgressive ? 'Stage' : 'Level'} ${levelIndex + 1} · '
                      '${_LevelChip.formatLength(levels[levelIndex])} clip · '
                      '${_pointsFor(levelIndex)} pts if correct'
                      '${isProgressive && levelIndex < levels.length - 1 ? ' · more soon' : ''}',
            key: ValueKey('$isLocked-$timedOut-$levelIndex'),
            style: AppTypography.label.copyWith(
              color: timedOut
                  ? AppColors.error
                  : isLocked
                  ? context.colors.textSecondary
                  : AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.lengthMs,
    required this.level,
    required this.points,
    required this.isCurrent,
    required this.isPassed,
    this.onTap,
  });

  final int lengthMs;
  final int level;

  /// `500` -> `"0.5s"`, `3000` -> `"3s"`.
  static String formatLength(int ms) => ms % 1000 == 0 ? '${ms ~/ 1000}s' : '${ms / 1000}s';
  final int points;
  final bool isCurrent;
  final bool isPassed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = isCurrent
        ? Colors.black
        : isPassed
        ? colors.textDisabled
        : colors.textPrimary;

    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdRadius,
          color: isCurrent ? AppColors.primary : colors.surfaceElevated,
          border: Border.all(
            color: isCurrent
                ? AppColors.primary
                : isPassed
                ? colors.divider
                : AppColors.primary.withValues(alpha: 0.35),
          ),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Text(
              formatLength(lengthMs),
              style: AppTypography.title.copyWith(color: foreground, fontWeight: FontWeight.w800),
            ),
            Text('Lv $level', style: AppTypography.caption.copyWith(color: foreground)),
            const SizedBox(height: 2),
            Text(
              '$points pts',
              style: AppTypography.caption.copyWith(
                color: isCurrent ? Colors.black87 : (isPassed ? colors.textDisabled : AppColors.scoreGold),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizResultsView extends StatelessWidget {
  const _QuizResultsView({required this.quiz, required this.session, required this.gameOver});

  final Quiz quiz;
  final QuizSession session;

  /// A streak/lives game ended by running out, rather than by finishing
  /// every question.
  final bool gameOver;

  @override
  Widget build(BuildContext context) {
    final totalAnswered = session.correctAnswers + session.wrongAnswers;
    final accuracy = totalAnswered == 0 ? 0.0 : session.correctAnswers / totalAnswered;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                      height: 140,
                      width: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.scoreGold.withValues(alpha: 0.28),
                            AppColors.scoreGold.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(begin: 0.85, end: 1.05, duration: 1600.ms, curve: Curves.easeInOut),
                const Icon(Icons.emoji_events, size: 64, color: AppColors.scoreGold)
                    .animate()
                    .scaleXY(begin: 0.4, end: 1, duration: 500.ms, curve: Curves.easeOutBack)
                    .fadeIn(duration: 250.ms),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              gameOver
                  ? (quiz.gameMode == GameMode.streak
                        ? 'Streak over — ${session.correctAnswers} in a row!'
                        : 'Out of lives!')
                  : 'Quiz complete!',
              style: AppTypography.headline,
            ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOut),
            const SizedBox(height: AppSpacing.sm),
            Text(
              Formatters.score(session.score),
              style: AppTypography.scoreDisplay,
            ).animate().fadeIn(delay: 150.ms, duration: 300.ms),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _StatColumn(
                  icon: Icons.track_changes,
                  color: AppColors.info,
                  label: 'Accuracy',
                  value: Formatters.percent(accuracy),
                ),
                _StatColumn(
                  icon: Icons.check_circle_outline,
                  color: AppColors.success,
                  label: 'Correct',
                  value: '${session.correctAnswers}/$totalAnswered',
                ),
                _StatColumn(
                  icon: Icons.local_fire_department,
                  color: AppColors.streakFlame,
                  label: 'Best streak',
                  value: '${session.bestStreak}',
                ),
              ],
            ).animate().fadeIn(delay: 250.ms, duration: 300.ms).slideY(begin: 0.08, end: 0),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'New quiz',
              onPressed: () => context.pop(),
            ).animate().fadeIn(delay: 350.ms, duration: 300.ms),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Back to home',
              variant: AppButtonVariant.outline,
              onPressed: () => context.go('/home'),
            ).animate().fadeIn(delay: 400.ms, duration: 300.ms),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: AppTypography.title),
        const SizedBox(height: 2),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}

/// Mode / length / difficulty chips shown in the "Ready?" dialog.
class _ReadyDetails extends StatelessWidget {
  const _ReadyDetails({required this.quiz});

  final Quiz quiz;

  @override
  Widget build(BuildContext context) {
    final mode = quiz.gameMode;
    final difficulty = quiz.difficulty.name;
    final chips = [
      (icon: mode.icon, label: mode.displayName, color: mode.color),
      (
        icon: Icons.queue_music_rounded,
        label: mode.isEndless ? "Until you're out" : '${quiz.questionCount} songs',
        color: AppColors.info,
      ),
      (
        icon: Icons.speed_rounded,
        label: '${difficulty[0].toUpperCase()}${difficulty.substring(1)}',
        color: AppColors.secondary,
      ),
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final (i, chip) in chips.indexed)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs + 2),
            decoration: BoxDecoration(
              color: chip.color.withValues(alpha: 0.14),
              borderRadius: AppRadius.fullRadius,
              border: Border.all(color: chip.color.withValues(alpha: 0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(chip.icon, size: 16, color: chip.color),
                const SizedBox(width: AppSpacing.xs + 2),
                Text(
                  chip.label,
                  style: context.textTheme.labelLarge?.copyWith(color: context.colors.textPrimary),
                ),
              ],
            ),
          ).animate().fadeIn(delay: (120 + i * 70).ms, duration: 250.ms).slideY(begin: 0.3, end: 0),
      ],
    );
  }
}
