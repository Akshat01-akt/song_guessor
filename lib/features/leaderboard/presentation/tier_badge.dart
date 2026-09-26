import 'package:flutter/material.dart';
import '../../../app/theme/theme.dart';
import '../domain/models/leaderboard_models.dart';

extension RankTierStyle on RankTier {
  String get label => name[0].toUpperCase() + name.substring(1);

  Color get color => switch (this) {
    RankTier.bronze => const Color(0xFFB08868),
    RankTier.silver => const Color(0xFF9EA5AB),
    RankTier.gold => AppColors.scoreGold,
    RankTier.platinum => const Color(0xFF79A3A0),
    RankTier.diamond => AppColors.info,
    RankTier.legend => AppColors.secondary,
  };

  IconData get icon => switch (this) {
    RankTier.bronze || RankTier.silver || RankTier.gold => Icons.military_tech_rounded,
    RankTier.platinum => Icons.workspace_premium_rounded,
    RankTier.diamond => Icons.diamond_rounded,
    RankTier.legend => Icons.emoji_events_rounded,
  };
}

/// Pill showing a player's rank tier. [compact] drops the label, for tight
/// leaderboard rows.
class TierBadge extends StatelessWidget {
  const TierBadge({super.key, required this.tier, this.compact = false});

  final RankTier tier;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = tier.color;
    return Tooltip(
      message: '${tier.label} tier',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 4 : AppSpacing.sm, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: AppRadius.fullRadius,
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tier.icon, size: 14, color: color),
            if (!compact) ...[
              const SizedBox(width: 4),
              Text(tier.label, style: AppTypography.caption.copyWith(color: color, fontWeight: FontWeight.w700)),
            ],
          ],
        ),
      ),
    );
  }
}
