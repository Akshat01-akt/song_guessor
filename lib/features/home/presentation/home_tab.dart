import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../daily/data/daily_challenge_api.dart';
import '../../daily/domain/models/daily_challenge.dart';
import '../../profile/data/profile_api.dart';
import '../../quiz/data/quiz_repository.dart';
import '../../quiz/domain/models/quiz_models.dart';

/// Real content for the Home tab: greeting + day streak, Quick Play, the
/// source-based quiz modes and the Daily Challenge.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  Future<void> _startQuickPlay(BuildContext context, WidgetRef ref) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: AppLoader(size: 32)),
    );
    try {
      final quiz = await ref
          .read(quizRepositoryProvider)
          .createQuiz(
            sourceType: QuizSourceType.random,
            difficulty: QuizDifficulty.medium,
            questionCount: AppConstants.defaultQuestionCount,
          );
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) context.push('/quiz/play', extra: quiz);
    } catch (e) {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) context.showSnackBar(mapErrorToMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final username = ref.watch(authNotifierProvider).value?.username ?? 'there';
    final dailyStatus = ref.watch(dailyChallengeProvider).value?.status;

    final modes = [
      (
        icon: Icons.mic,
        title: 'Artist Quiz',
        subtitle: 'How well do you know one artist?',
        color: AppColors.secondary,
        sourceType: QuizSourceType.artist,
      ),
      (
        icon: Icons.headphones,
        title: 'Genre Quiz',
        subtitle: 'Pick a genre, guess its hits',
        color: AppColors.info,
        sourceType: QuizSourceType.genre,
      ),
      (
        icon: Icons.link,
        title: 'Playlist Quiz',
        subtitle: 'Paste a link and guess the songs',
        color: AppColors.warning,
        sourceType: QuizSourceType.playlist,
      ),
      (
        icon: Icons.bolt,
        title: 'Daily Challenge',
        subtitle: 'One shared quiz for everyone today',
        color: AppColors.scoreGold,
        sourceType: null,
      ),
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          AppSpacing.lg,
          AppSpacing.pageHorizontal,
          AppSpacing.xxl,
        ),
        children: [
          _WelcomeHeader(
            username: username,
          ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
          const SizedBox(height: AppSpacing.xl),

          const _SectionLabel(
            'Quick Play',
          ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
          const SizedBox(height: AppSpacing.sm),
          _QuickPlayHero(onTap: () => _startQuickPlay(context, ref))
              .animate()
              .fadeIn(delay: 120.ms, duration: 350.ms)
              .slideY(begin: 0.08, end: 0),
          const SizedBox(height: AppSpacing.xl),

          const _SectionLabel(
            'Choose a mode',
          ).animate().fadeIn(delay: 150.ms, duration: 300.ms),
          const SizedBox(height: AppSpacing.sm),
          for (var row = 0; row < modes.length; row += 2) ...[
            if (row > 0) const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                for (var i = row; i < row + 2; i++) ...[
                  if (i > row) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: i >= modes.length
                        ? const SizedBox.shrink()
                        : QuizTypeCard(
                                icon: modes[i].icon,
                                title: modes[i].title,
                                subtitle: modes[i].subtitle,
                                accentColor: modes[i].color,
                                // Daily Challenge (the one mode without a sourceType
                                // here) gets its own screen and a status badge.
                                badge: modes[i].sourceType != null
                                    ? null
                                    : switch (dailyStatus) {
                                        DailyChallengeStatus.available => 'New',
                                        DailyChallengeStatus.completed => 'Done',
                                        _ => null,
                                      },
                                onTap: modes[i].sourceType == null
                                    ? () => context.push('/daily')
                                    : () => context.push(
                                        '/quiz/config',
                                        extra: modes[i].sourceType,
                                      ),
                              )
                              .animate()
                              .fadeIn(
                                delay: (180 + i * 70).ms,
                                duration: 300.ms,
                              )
                              .slideY(
                                begin: 0.12,
                                end: 0,
                                curve: Curves.easeOut,
                              ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Top-of-screen greeting banner — a gradient container with a decorative
/// watermark icon, grouping the greeting and streak into one visual anchor
/// instead of loose text on the background.
class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.username});

  final String username;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              AppColors.primary.withValues(alpha: 0.16),
              context.colors.surface,
            ),
            Color.alphaBlend(
              AppColors.secondary.withValues(alpha: 0.10),
              context.colors.surface,
            ),
          ],
        ),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -18,
            child: Icon(
              Icons.music_note_rounded,
              size: 110,
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hey, $username', style: AppTypography.headline),
              const SizedBox(height: AppSpacing.xs),
              _StreakBadge(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small uppercase label used above each home-screen section.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTypography.label.copyWith(
        color: context.colors.textSecondary,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _StreakBadge extends ConsumerWidget {
  const _StreakBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dayStreak = ref.watch(userStatsProvider).value?.dayStreak ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.streakFlame.withValues(alpha: 0.14),
        borderRadius: AppRadius.fullRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
                Icons.local_fire_department,
                size: 16,
                color: AppColors.streakFlame,
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scaleXY(
                begin: 1,
                end: 1.18,
                duration: 700.ms,
                curve: Curves.easeInOut,
              ),
          const SizedBox(width: 4),
          Text(
            '$dayStreak day streak',
            style: AppTypography.label.copyWith(color: AppColors.streakFlame),
          ),
        ],
      ),
    );
  }
}

/// Bigger, gradient-backed entry point for the fastest way into a quiz —
/// visually distinct from the QuizTypeCard list below it.
class _QuickPlayHero extends StatelessWidget {
  const _QuickPlayHero({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: AppRadius.xlRadius,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryVariant],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -30,
              child: Icon(
                Icons.album_rounded,
                size: 150,
                color: Colors.black.withValues(alpha: 0.08),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const EqualizerBars(color: Colors.black, height: 28),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Quick Play',
                          style: AppTypography.headline.copyWith(
                            color: Colors.black,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Random songs, medium difficulty — jump right in',
                    style: AppTypography.bodyMedium.copyWith(
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: AppRadius.fullRadius,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'Play now',
                          style: AppTypography.label.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
