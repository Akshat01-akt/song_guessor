import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/theme.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../quiz/domain/models/quiz_models.dart';
import '../../quiz/presentation/game_mode_style.dart';
import '../data/leaderboard_api.dart';
import '../domain/models/leaderboard_models.dart';
import 'leaderboard_widgets.dart';
import 'tier_badge.dart';

/// Rank tab: pick a period and a mode, see the top players (podium for the
/// top 3), with the player's own standing pinned at the bottom.
class LeaderboardTab extends ConsumerStatefulWidget {
  const LeaderboardTab({super.key});

  @override
  ConsumerState<LeaderboardTab> createState() => _LeaderboardTabState();
}

class _LeaderboardTabState extends ConsumerState<LeaderboardTab> {
  LeaderboardPeriod _period = LeaderboardPeriod.allTime;
  GameMode? _mode; // null = all modes

  @override
  Widget build(BuildContext context) {
    final query = (period: _period, mode: _mode);
    final board = ref.watch(leaderboardProvider(query));
    final myId = ref.watch(authNotifierProvider).value?.id;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.md,
              AppSpacing.pageHorizontal,
              0,
            ),
            child: _PeriodTabs(value: _period, onChanged: (p) => setState(() => _period = p)),
          ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageHorizontal, vertical: AppSpacing.sm),
              children: [
                _ModeChip(
                  label: 'All modes',
                  icon: Icons.public,
                  color: AppColors.primary,
                  selected: _mode == null,
                  onTap: () => setState(() => _mode = null),
                ),
                for (final mode in GameMode.values)
                  _ModeChip(
                    label: mode.displayName,
                    icon: mode.icon,
                    color: mode.color,
                    selected: _mode == mode,
                    onTap: () => setState(() => _mode = mode),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => ref.refresh(leaderboardProvider(query).future).catchError((_) => board.requireValue),
              child: board.when(
                skipLoadingOnRefresh: true,
                data: (page) => _BoardList(page: page, myId: myId),
                loading: () => ListView(
                  padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
                  children: [
                    const ShimmerPlaceholder(height: 180),
                    for (var i = 0; i < 5; i++) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const ShimmerPlaceholder(height: 60),
                    ],
                  ],
                ),
                error: (e, _) => AppErrorState(
                  message: mapErrorToMessage(e),
                  onRetry: () => ref.invalidate(leaderboardProvider(query)),
                ),
              ),
            ),
          ),
          if (board.value case final page?) _MyStandingBar(page: page),
        ],
      ),
    );
  }
}

/// All time / Monthly / Weekly switcher: a pill track with the selected
/// period filled in the app's primary green.
class _PeriodTabs extends StatelessWidget {
  const _PeriodTabs({required this.value, required this.onChanged});

  final LeaderboardPeriod value;
  final ValueChanged<LeaderboardPeriod> onChanged;

  static const _labels = {
    LeaderboardPeriod.allTime: 'All time',
    LeaderboardPeriod.monthly: 'Monthly',
    LeaderboardPeriod.weekly: 'Weekly',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colors.surfaceElevated,
        borderRadius: AppRadius.fullRadius,
        border: Border.all(color: context.colors.divider),
      ),
      child: Row(
        children: [
          for (final period in LeaderboardPeriod.values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(period),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: period == value ? AppColors.primary : Colors.transparent,
                    borderRadius: AppRadius.fullRadius,
                  ),
                  child: Text(
                    _labels[period]!,
                    style: AppTypography.label.copyWith(
                      color: period == value ? Colors.black : context.colors.textSecondary,
                      fontWeight: period == value ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: PressableScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: selected ? color : context.colors.surfaceElevated,
            borderRadius: AppRadius.fullRadius,
            border: Border.all(color: selected ? color : color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: selected ? Colors.black : color),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.label.copyWith(
                  color: selected ? Colors.black : context.colors.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoardList extends StatelessWidget {
  const _BoardList({required this.page, required this.myId});

  final LeaderboardPage page;
  final String? myId;

  @override
  Widget build(BuildContext context) {
    if (page.entries.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: AppSpacing.xxl),
          AppEmptyState(
            icon: Icons.leaderboard_outlined,
            message: 'No scores on this board yet — finish a quiz to claim the top spot.',
          ),
        ],
      );
    }

    final podium = page.entries.take(3).toList();
    final rest = page.entries.skip(3).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.sm,
        AppSpacing.pageHorizontal,
        AppSpacing.lg,
      ),
      children: [
        _Podium(entries: podium, myId: myId).animate().fadeIn(duration: 300.ms).slideY(begin: 0.08, end: 0),
        const SizedBox(height: AppSpacing.md),
        for (final (i, entry) in rest.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          LeaderboardEntryRow(entry: entry, isMe: entry.userId == myId)
              .animate()
              .fadeIn(delay: (100 + i * 30).ms, duration: 250.ms)
              .slideX(begin: 0.05, end: 0),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          '${page.totalPlayers} ${page.totalPlayers == 1 ? 'player' : 'players'} on this board',
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
        ),
      ],
    );
  }
}

/// Top 3, laid out 2nd · 1st · 3rd with the winner raised. Always three
/// slots — an unclaimed place shows as an empty pedestal so #1 stays centered.
class _Podium extends StatelessWidget {
  const _Podium({required this.entries, required this.myId});

  final List<LeaderboardEntry> entries;
  final String? myId;

  static const _medalColors = [AppColors.scoreGold, Color(0xFF9EA5AB), Color(0xFFB08868)];
  static const _pedestalHeights = [96.0, 68.0, 52.0];

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: _StageLights()),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final i in const [1, 0, 2])
              Expanded(
                child: _PodiumSpot(
                  place: i + 1,
                  entry: i < entries.length ? entries[i] : null,
                  color: _medalColors[i],
                  pedestalHeight: _pedestalHeights[i],
                  isMe: i < entries.length && entries[i].userId == myId,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Two gold stage lights sweeping back and forth over the podium (the
/// website's `.stage-beam`).
class _StageLights extends StatefulWidget {
  const _StageLights();

  @override
  State<_StageLights> createState() => _StageLightsState();
}

class _StageLightsState extends State<_StageLights> with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _loop,
          builder: (context, _) => CustomPaint(painter: _StageLightsPainter(t: _loop.value)),
        ),
      ),
    );
  }
}

class _StageLightsPainter extends CustomPainter {
  _StageLightsPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final swing = sin(t * pi * 2) * 0.32;
    for (final (x, angle) in [(size.width * 0.2, swing), (size.width * 0.8, -swing)]) {
      canvas.save();
      canvas.translate(x, -10);
      canvas.rotate(angle);
      final beam = Path()
        ..moveTo(-8, 0)
        ..lineTo(8, 0)
        ..lineTo(size.width * 0.16, size.height * 1.1)
        ..lineTo(-size.width * 0.16, size.height * 1.1)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.scoreGold.withValues(alpha: 0.22), AppColors.scoreGold.withValues(alpha: 0)],
          ).createShader(Rect.fromLTWH(-size.width * 0.16, 0, size.width * 0.32, size.height * 1.1)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_StageLightsPainter old) => old.t != t;
}

class _PodiumSpot extends StatelessWidget {
  const _PodiumSpot({
    required this.place,
    required this.entry,
    required this.color,
    required this.pedestalHeight,
    required this.isMe,
  });

  final int place;

  /// Null when nobody holds this place yet.
  final LeaderboardEntry? entry;
  final Color color;
  final double pedestalHeight;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final entry = this.entry;
    final isFirst = place == 1;
    final avatarSize = isFirst ? 64.0 : 52.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        children: [
          if (isFirst)
            const AnimatedWatermark(icon: Icons.emoji_events_rounded, color: AppColors.scoreGold, size: 30, opacity: 1),
          if (entry == null) ...[
            Container(
              height: avatarSize,
              width: avatarSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.divider, width: 2),
              ),
              child: Icon(Icons.person_outline, color: context.colors.textDisabled),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text('Open spot', style: AppTypography.label.copyWith(color: context.colors.textDisabled)),
            // keeps the pedestal level with its neighbours' (name + badge rows)
            const SizedBox(height: 26),
          ] else ...[
            PlayerAvatar(username: entry.username, size: avatarSize, ringColor: color),
            const SizedBox(height: AppSpacing.xs),
            Text(
              isMe ? 'You' : entry.username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(color: isMe ? AppColors.primary : null),
            ),
            const SizedBox(height: 4),
            TierBadge(tier: entry.tier),
          ],
          const SizedBox(height: AppSpacing.xs),
          Container(
            height: pedestalHeight,
            width: double.infinity,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.md)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0.08)],
              ),
            ),
            child: Column(
              children: [
                Text('#$place', style: AppTypography.title.copyWith(fontWeight: FontWeight.w800)),
                if (entry != null)
                  Text(
                    Formatters.score(entry.points),
                    style: AppTypography.caption.copyWith(fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The player's own rank on the selected board, always visible below the list.
class _MyStandingBar extends StatelessWidget {
  const _MyStandingBar({required this.page});

  final LeaderboardPage page;

  /// Share of players ranked at or above [rank]: `3` of `200` -> `"1.5%"`,
  /// `20` of `80` -> `"25%"`.
  static String _topPercent(int rank, int total) {
    final pct = rank / total * 100;
    return pct < 10 ? '${pct.toStringAsFixed(1).replaceAll('.0', '')}%' : '${pct.round()}%';
  }

  @override
  Widget build(BuildContext context) {
    final rank = page.myRank;
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: context.colors.surfaceElevated,
        border: Border(top: BorderSide(color: AppColors.primary.withValues(alpha: 0.25))),
      ),
      child: LightSweep(
        color: AppColors.primary,
        child: Stack(
          children: [
            const Positioned(
              right: 90,
              top: -14,
              child: AnimatedWatermark(icon: Icons.emoji_events_rounded, color: AppColors.primary, size: 80, opacity: 0.08),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageHorizontal, vertical: AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.16),
                      borderRadius: AppRadius.mdRadius,
                    ),
                    child: Text(
                      rank == null ? '—' : '#$rank',
                      style: AppTypography.title.copyWith(color: AppColors.primary, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your rank', style: AppTypography.label),
                        Text(
                          rank == null
                              ? 'Play a quiz to get ranked here'
                              // "Top 67%" / "Top 100%" is more deflating than useful —
                              // only brag about the percentile in the top half.
                              : '${rank * 2 <= page.totalPlayers ? 'Top ${_topPercent(rank, page.totalPlayers)} · ' : ''}'
                                    'of ${page.totalPlayers} ${page.totalPlayers == 1 ? 'player' : 'players'}',
                          style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  TierBadge(tier: page.myTier),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    Formatters.score(page.myPoints),
                    style: AppTypography.title.copyWith(color: pointsColor(context), fontWeight: FontWeight.w800),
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
