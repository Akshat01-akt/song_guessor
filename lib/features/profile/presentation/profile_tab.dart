import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/theme.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/domain/models/user_model.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../leaderboard/presentation/tier_badge.dart';
import '../../quiz/domain/models/quiz_models.dart';
import '../../quiz/presentation/game_mode_style.dart';
import '../../quiz/presentation/quiz_source_style.dart';
import '../data/profile_api.dart';
import '../domain/models/profile_models.dart';

/// Profile tab: who you are, lifetime stats, recent quizzes, and log out.
/// Pull down to refresh; stats also refresh on their own after each quiz.
class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(userStatsProvider);
    ref.invalidate(quizHistoryProvider);
    await Future.wait([ref.read(userStatsProvider.future), ref.read(quizHistoryProvider.future)]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).value;
    final stats = ref.watch(userStatsProvider);
    final history = ref.watch(quizHistoryProvider);

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _refresh(ref).catchError((_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.lg,
            AppSpacing.pageHorizontal,
            AppSpacing.xxl,
          ),
          children: [
            if (user != null)
              _ProfileHeader(user: user).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
            const SizedBox(height: AppSpacing.xl),

            const _SectionLabel('Rank'),
            const SizedBox(height: AppSpacing.sm),
            stats.when(
              data: (s) => _RankCard(stats: s).animate().fadeIn(delay: 60.ms, duration: 300.ms),
              loading: () => const ShimmerPlaceholder(height: 150),
              error: (e, _) => _InlineError(
                message: mapErrorToMessage(e),
                onRetry: () => ref.invalidate(userStatsProvider),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            const _SectionLabel('Your stats'),
            const SizedBox(height: AppSpacing.sm),
            stats.when(
              data: (s) => _StatsGrid(stats: s).animate().fadeIn(delay: 100.ms, duration: 300.ms),
              loading: () => const ShimmerPlaceholder(height: 220),
              error: (e, _) => _InlineError(
                message: mapErrorToMessage(e),
                onRetry: () => ref.invalidate(userStatsProvider),
              ),
            ),
            if (stats.value case final s? when s.modes.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              const _SectionLabel('Points by mode'),
              const SizedBox(height: AppSpacing.sm),
              for (final (i, mode) in s.modes.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                _ModeStatsTile(mode: mode).animate().fadeIn(delay: (120 + i * 40).ms, duration: 280.ms),
              ],
            ],
            const SizedBox(height: AppSpacing.xl),

            const _SectionLabel('Recent quizzes'),
            const SizedBox(height: AppSpacing.sm),
            history.when(
              data: (items) => items.isEmpty
                  ? const _EmptyHistory()
                  : Column(
                      children: [
                        for (final (i, item) in items.indexed) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.sm),
                          _HistoryTile(item: item)
                              .animate()
                              .fadeIn(delay: (150 + i * 50).ms, duration: 280.ms)
                              .slideX(begin: 0.05, end: 0, curve: Curves.easeOut),
                        ],
                      ],
                    ),
              loading: () => Column(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.sm),
                    const ShimmerPlaceholder(height: 72),
                  ],
                ],
              ),
              error: (e, _) => _InlineError(
                message: mapErrorToMessage(e),
                onRetry: () => ref.invalidate(quizHistoryProvider),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            AppButton(
              label: 'Log out',
              icon: Icons.logout,
              variant: AppButtonVariant.outline,
              onPressed: () async {
                final confirmed = await showAppConfirmDialog(
                  context,
                  title: 'Log out?',
                  message: "You'll need to log in again to play.",
                  confirmLabel: 'Log out',
                  isDestructive: true,
                );
                if (confirmed) await ref.read(authNotifierProvider.notifier).logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final UserModel user;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];

  @override
  Widget build(BuildContext context) {
    final joined = user.createdAt.toLocal();
    // Styled like Home's Quick Play card: record-player stage behind, sonar
    // rings and rising notes around the avatar.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadius.xlRadius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8A6F9A), Color(0xFF5E7D6A)],
        ),
        boxShadow: [
          BoxShadow(color: AppColors.secondary.withValues(alpha: 0.2), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: VinylStage(labelColor: AppColors.scoreGold, barColor: Colors.white)),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, 110, AppSpacing.xl),
            child: Row(
              children: [
                SonarNotes(
                  color: Colors.white,
                  circle: true,
                  child: Container(
                    height: 64,
                    width: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.scoreGold, AppColors.streakFlame],
                      ),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
                    ),
                    child: Text(
                      user.username.isEmpty ? '?' : user.username[0].toUpperCase(),
                      style: AppTypography.headline.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: AppRadius.fullRadius,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const EqualizerBars(color: Colors.white, barCount: 3, height: 12),
                            const SizedBox(width: 6),
                            Text(
                              'Now playing',
                              style: AppTypography.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        user.username,
                        style: AppTypography.title.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: AppTypography.bodyMedium.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Member since ${_months[joined.month - 1]} ${joined.year}',
                        style: AppTypography.caption.copyWith(color: Colors.white.withValues(alpha: 0.75)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTypography.label.copyWith(color: context.colors.textSecondary, letterSpacing: 1.1),
    );
  }
}

/// Tier badge, global rank, this week's points and progress to the next tier.
class _RankCard extends StatelessWidget {
  const _RankCard({required this.stats});

  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    final tier = stats.tier;
    final color = tier.name.color;
    final next = tier.nextMinPoints;
    final progress = next == null
        ? 1.0
        : ((stats.totalScore - tier.minPoints) / (next - tier.minPoints)).clamp(0.0, 1.0);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadius.xlRadius,
        color: Color.alphaBlend(color.withValues(alpha: 0.10), context.colors.surface),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: LightSweep(
        color: color,
        strength: 0.16,
        child: Stack(
          children: [
            Positioned(
              right: -30,
              bottom: -40,
              child: AnimatedWatermark(icon: tier.name.icon, color: color, size: 140, opacity: 0.1),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 52,
                        width: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.2)),
                        child: Icon(tier.name.icon, color: color, size: 30),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${tier.name.label} tier',
                              style: AppTypography.title.copyWith(color: color, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${Formatters.score(stats.totalScore)} points earned',
                              style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            stats.globalRank == null ? '—' : '#${stats.globalRank}',
                            style: AppTypography.title.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text('Global', style: AppTypography.caption.copyWith(color: context.colors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: AppRadius.fullRadius,
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.15),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          next == null
                              ? 'Top tier reached'
                              : '${Formatters.score(next - stats.totalScore)} to ${tier.nextName!.label}',
                          style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
                        ),
                      ),
                      Text(
                        '+${Formatters.score(stats.weeklyPoints)} this week',
                        style: AppTypography.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                      ),
                    ],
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

class _ModeStatsTile extends StatelessWidget {
  const _ModeStatsTile({required this.mode});

  final ModeStats mode;

  @override
  Widget build(BuildContext context) {
    final type = mode.gameMode;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -24,
            top: -26,
            child: AnimatedWatermark(icon: type.icon, color: type.color, size: 72, opacity: 0.1),
          ),
          Row(
          children: [
            Container(
              height: 40,
              width: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: type.color.withValues(alpha: 0.16), borderRadius: AppRadius.mdRadius),
              child: Icon(type.icon, color: type.color, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(type.displayName, style: AppTypography.label.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(
                    '${mode.gamesPlayed} played · ${Formatters.percent(mode.accuracy)} accuracy · '
                    'best ${Formatters.score(mode.bestScore)}',
                    style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              Formatters.score(mode.totalScore),
              style: AppTypography.title.copyWith(color: AppColors.scoreGold, fontWeight: FontWeight.w800),
            ),
        ],
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (Icons.sports_esports_outlined, AppColors.info, 'Games played', '${stats.gamesPlayed}'),
      (Icons.stars_rounded, AppColors.scoreGold, 'Total score', Formatters.score(stats.totalScore)),
      (Icons.track_changes, AppColors.primary, 'Accuracy', Formatters.percent(stats.accuracy)),
      (Icons.check_circle_outline, AppColors.success, 'Correct answers', '${stats.correctAnswers}'),
      (Icons.local_fire_department, AppColors.streakFlame, 'Best streak', '${stats.bestStreak}'),
      (Icons.calendar_today_outlined, AppColors.secondary, 'Day streak', '${stats.dayStreak}'),
    ];

    return Column(
      children: [
        for (var row = 0; row < tiles.length; row += 2) ...[
          if (row > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var i = row; i < row + 2; i++) ...[
                if (i > row) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatTile(
                    icon: tiles[i].$1,
                    color: tiles[i].$2,
                    label: tiles[i].$3,
                    value: tiles[i].$4,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.color, required this.label, required this.value});

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.08), context.colors.surface),
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            bottom: -16,
            child: AnimatedWatermark(icon: icon, color: color, size: 64, opacity: 0.12),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.16), shape: BoxShape.circle),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        style: AppTypography.title.copyWith(fontWeight: FontWeight.w800),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        label,
                        style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item});

  final QuizHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final QuizSourceType(:icon, :color, displayName: sourceName) = item.sourceType;
    // Non-classic games are named by their game mode ("Speed Guess"),
    // classic ones by their song source ("Artist Quiz").
    final modeName = item.gameMode == GameMode.classic ? sourceName : item.gameMode.displayName;
    final answered = item.correctAnswers + item.wrongAnswers;
    final difficulty = item.difficulty.name[0].toUpperCase() + item.difficulty.name.substring(1);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: AppRadius.mdRadius,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.quizName ?? modeName,
                  style: AppTypography.label.copyWith(fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '$difficulty · ${item.correctAnswers}/$answered correct · '
                  '${Formatters.timeAgo(item.completedAt.toLocal())}',
                  style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            Formatters.score(item.score),
            style: AppTypography.title.copyWith(color: AppColors.scoreGold, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Icon(Icons.library_music_outlined, color: context.colors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'No quizzes yet — finish one and it shows up here.',
              style: AppTypography.bodyMedium.copyWith(color: context.colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(message, style: AppTypography.bodyMedium)),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
