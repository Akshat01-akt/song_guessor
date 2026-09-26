import 'package:flutter/material.dart';
import '../../../app/theme/theme.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../domain/models/leaderboard_models.dart';
import 'tier_badge.dart';

/// Gold reads well on the dark theme but washes out on white — use a
/// deeper amber for point totals in light mode.
Color pointsColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColors.scoreGold
    : const Color(0xFF9A7A3A);

/// One ranked player, highlighted when it's the viewer.
class LeaderboardEntryRow extends StatelessWidget {
  const LeaderboardEntryRow({super.key, required this.entry, required this.isMe});

  final LeaderboardEntry entry;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isMe
            ? Color.alphaBlend(
                AppColors.primary.withValues(alpha: 0.12),
                context.colors.surface,
              )
            : context.colors.surface,
        borderRadius: AppRadius.lgRadius,
        border: isMe
            ? Border.all(color: AppColors.primary.withValues(alpha: 0.4))
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '#${entry.rank}',
              style: AppTypography.label.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ),
          PlayerAvatar(
            username: entry.username,
            size: 36,
            ringColor: entry.tier.color,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              isMe ? '${entry.username} (you)' : entry.username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(fontSize: 15),
            ),
          ),
          TierBadge(tier: entry.tier, compact: true),
          const SizedBox(width: AppSpacing.md),
          Text(
            Formatters.score(entry.points),
            style: AppTypography.label.copyWith(
              color: pointsColor(context),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Initial-letter avatar with a colored ring (medal or tier color).
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, 
    required this.username,
    required this.size,
    required this.ringColor,
  });

  final String username;
  final double size;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(
          ringColor.withValues(alpha: 0.22),
          context.colors.surface,
        ),
        border: Border.all(color: ringColor, width: 2),
      ),
      child: Text(
        username.isEmpty ? '?' : username[0].toUpperCase(),
        style: AppTypography.title.copyWith(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
