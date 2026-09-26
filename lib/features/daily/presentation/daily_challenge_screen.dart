import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../leaderboard/presentation/leaderboard_widgets.dart';
import '../data/daily_challenge_api.dart';
import '../domain/models/daily_challenge.dart';

/// Today's shared quiz: what it is, when it resets, the player's result or
/// a Play button (one attempt), their daily streak, and today's leaderboard.
class DailyChallengeScreen extends ConsumerWidget {
  const DailyChallengeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(dailyChallengeProvider);
    ref.invalidate(dailyLeaderboardProvider);
    await Future.wait([ref.read(dailyChallengeProvider.future), ref.read(dailyLeaderboardProvider.future)]);
  }

  // The one-attempt warning lives in the quiz screen's "Ready?" dialog —
  // fetching the quiz doesn't use the attempt, starting the session does.
  Future<void> _play(BuildContext context, WidgetRef ref) async {
    showAppLoadingDialog(context, message: "Loading today's challenge...");
    try {
      final quiz = await ref.read(dailyChallengeApiProvider).getQuiz();
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) await context.push('/quiz/play', extra: quiz);
    } catch (e) {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) context.showSnackBar(mapErrorToMessage(e));
    }
    // Back from the quiz (or a failed start): the status has changed either way.
    ref.invalidate(dailyChallengeProvider);
    ref.invalidate(dailyLeaderboardProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenge = ref.watch(dailyChallengeProvider);
    final board = ref.watch(dailyLeaderboardProvider);
    final myId = ref.watch(authNotifierProvider).value?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Challenge')),
      body: MusicBackground(
        variant: MusicBackdrop.play,
        child: SafeArea(
          child: challenge.when(
            loading: () => AppLoader.fullScreen(message: "Loading today's challenge..."),
            error: (e, _) => AppErrorState(
              message: mapErrorToMessage(e),
              onRetry: () => ref.invalidate(dailyChallengeProvider),
            ),
            data: (daily) => RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => _refresh(ref).catchError((_) {}),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.md,
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxl,
                ),
                children: [
                  _ChallengeHeader(daily: daily).animate().fadeIn(duration: 300.ms).slideY(begin: 0.08, end: 0),
                  const SizedBox(height: AppSpacing.lg),
                  _StreakBanner(daily: daily).animate().fadeIn(delay: 80.ms, duration: 300.ms),
                  const SizedBox(height: AppSpacing.lg),
                  switch (daily.status) {
                    DailyChallengeStatus.available => AppButton(
                      label: 'Play today\'s challenge',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () => _play(context, ref),
                    ),
                    DailyChallengeStatus.inProgress => const _InfoCard(
                      icon: Icons.hourglass_bottom_rounded,
                      message: "You started today's challenge but didn't finish it, so today's attempt is used. "
                          'A new challenge starts at the reset.',
                    ),
                    DailyChallengeStatus.completed => _ResultCard(daily: daily),
                  }.animate().fadeIn(delay: 140.ms, duration: 300.ms),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    "TODAY'S LEADERBOARD",
                    style: AppTypography.label.copyWith(color: context.colors.textSecondary, letterSpacing: 1.1),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  board.when(
                    loading: () => Column(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.sm),
                          const ShimmerPlaceholder(height: 56),
                        ],
                      ],
                    ),
                    error: (e, _) => _InfoCard(icon: Icons.error_outline, message: mapErrorToMessage(e)),
                    data: (page) => page.entries.isEmpty
                        ? const _InfoCard(
                            icon: Icons.emoji_events_outlined,
                            message: "Nobody has finished today's challenge yet — be the first.",
                          )
                        : Column(
                            children: [
                              for (final (i, entry) in page.entries.indexed) ...[
                                if (i > 0) const SizedBox(height: AppSpacing.sm),
                                LeaderboardEntryRow(entry: entry, isMe: entry.userId == myId)
                                    .animate()
                                    .fadeIn(delay: (180 + i * 40).ms, duration: 250.ms)
                                    .slideX(begin: 0.05, end: 0),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Date, what the quiz is, and a live countdown to the reset. When the
/// countdown hits zero it refetches, which creates/loads the new day's
/// challenge.
class _ChallengeHeader extends ConsumerStatefulWidget {
  const _ChallengeHeader({required this.daily});

  final DailyChallenge daily;

  @override
  ConsumerState<_ChallengeHeader> createState() => _ChallengeHeaderState();
}

class _ChallengeHeaderState extends ConsumerState<_ChallengeHeader> {
  Timer? _ticker;

  static const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (DateTime.now().isAfter(widget.daily.resetsAt)) {
        ref.invalidate(dailyChallengeProvider);
        ref.invalidate(dailyLeaderboardProvider);
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final daily = widget.daily;
    final date = daily.challengeDate;
    final left = daily.resetsAt.difference(DateTime.now());
    final countdown = left.isNegative
        ? 'New challenge loading...'
        : 'New challenge in ${left.inHours}h ${left.inMinutes % 60}m';
    final difficulty = daily.difficulty.name[0].toUpperCase() + daily.difficulty.name.substring(1);

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.xlRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(AppColors.scoreGold.withValues(alpha: 0.24), context.colors.surface),
            Color.alphaBlend(AppColors.streakFlame.withValues(alpha: 0.10), context.colors.surface),
          ],
        ),
        border: Border.all(color: AppColors.scoreGold.withValues(alpha: 0.35)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -24,
            child: Icon(Icons.today_rounded, size: 120, color: AppColors.scoreGold.withValues(alpha: 0.10)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_weekdays[date.weekday - 1]}, ${_months[date.month - 1]} ${date.day}',
                style: AppTypography.headline,
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 16, color: context.colors.textSecondary),
                  const SizedBox(width: 4),
                  Text(countdown, style: AppTypography.caption.copyWith(color: context.colors.textSecondary)),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _Fact(icon: Icons.music_note_rounded, label: '${daily.questionCount} songs'),
                  _Fact(icon: Icons.tune_rounded, label: difficulty),
                  _Fact(icon: Icons.people_alt_outlined, label: '${daily.totalPlayers} played'),
                  const _Fact(icon: Icons.looks_one_outlined, label: 'One attempt'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
      decoration: BoxDecoration(
        color: context.colors.surface.withValues(alpha: 0.7),
        borderRadius: AppRadius.fullRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.colors.textSecondary),
          const SizedBox(width: 4),
          Text(label, style: AppTypography.caption.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _StreakBanner extends StatelessWidget {
  const _StreakBanner({required this.daily});

  final DailyChallenge daily;

  @override
  Widget build(BuildContext context) {
    final streak = daily.dailyStreak;
    final completed = daily.status == DailyChallengeStatus.completed;
    final bonus = '+${daily.streakBonus}';
    final message = completed
        ? '$streak-day streak — $bonus bonus included in your score'
        : daily.status == DailyChallengeStatus.inProgress
        ? (streak > 0 ? 'Your $streak-day streak resets tomorrow' : 'Finish a challenge to start a streak')
        : streak > 0
        ? '$streak-day streak — play today for a $bonus bonus'
        : 'Play today to start a streak ($bonus bonus)';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.streakFlame.withValues(alpha: 0.12),
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: AppColors.streakFlame.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_fire_department, color: AppColors.streakFlame),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(message, style: AppTypography.label.copyWith(color: AppColors.streakFlame))),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.daily});

  final DailyChallenge daily;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Today's score", style: AppTypography.caption.copyWith(color: context.colors.textSecondary)),
                Text(
                  Formatters.score(daily.myScore ?? 0),
                  style: AppTypography.headline.copyWith(color: pointsColor(context), fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                daily.myRank == null ? '—' : '#${daily.myRank}',
                style: AppTypography.headline.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                'of ${daily.totalPlayers} today',
                style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Icon(icon, color: context.colors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(message, style: AppTypography.bodyMedium.copyWith(color: context.colors.textSecondary)),
          ),
        ],
      ),
    );
  }
}
