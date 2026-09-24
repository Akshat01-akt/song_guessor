import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../utils/context_extensions.dart';
import 'pressable_scale.dart';

enum SongOptionState { defaultState, selected, correct, wrong }

/// A single multiple-choice answer in the quiz game screen. [state] drives
/// the color so the engine can reveal correct/wrong after submission
/// without the caller re-deriving colors each time. Locking in a wrong
/// guess shakes the tile; the correct answer gets a small confirming bump
/// — visible even on the option the player didn't pick.
class SongOptionTile extends StatelessWidget {
  const SongOptionTile({
    super.key,
    required this.label,
    required this.state,
    this.onTap,
  });

  final String label;
  final SongOptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (bg, border) = switch (state) {
      SongOptionState.defaultState => (colors.answerDefault, colors.divider),
      SongOptionState.selected => (colors.answerSelected, AppColors.secondary),
      SongOptionState.correct => (
        AppColors.answerCorrect.withValues(alpha: 0.2),
        AppColors.answerCorrect,
      ),
      SongOptionState.wrong => (
        AppColors.answerWrong.withValues(alpha: 0.2),
        AppColors.answerWrong,
      ),
    };

    final icon = switch (state) {
      SongOptionState.correct => const Icon(Icons.check_circle, color: AppColors.answerCorrect),
      SongOptionState.wrong => const Icon(Icons.cancel, color: AppColors.answerWrong),
      _ => null,
    };

    final tile = Material(
      color: bg,
      borderRadius: AppRadius.mdRadius,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdRadius,
          border: Border.all(color: border, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppTypography.bodyLarge)),
            ?icon,
          ],
        ),
      ),
    );

    final pressable = PressableScale(onTap: onTap, child: tile);

    return switch (state) {
      SongOptionState.correct => pressable
          .animate(key: ValueKey(state))
          .scaleXY(begin: 1, end: 1.04, duration: 160.ms, curve: Curves.easeOut)
          .then()
          .scaleXY(begin: 1.04, end: 1, duration: 140.ms),
      SongOptionState.wrong => pressable.animate(key: ValueKey(state)).shakeX(hz: 5, amount: 6),
      _ => pressable,
    };
  }
}
