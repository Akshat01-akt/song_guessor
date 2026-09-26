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
/// without the caller re-deriving colors each time. Colors cross-fade
/// between states; locking in a wrong guess gives a short shake and the
/// correct answer a small confirming bump — visible even on the option the
/// player didn't pick.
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
      SongOptionState.selected => (colors.answerSelected, AppColors.primary),
      SongOptionState.correct => (
        Color.alphaBlend(AppColors.answerCorrect.withValues(alpha: 0.16), colors.surface),
        AppColors.answerCorrect,
      ),
      SongOptionState.wrong => (
        Color.alphaBlend(AppColors.answerWrong.withValues(alpha: 0.14), colors.surface),
        AppColors.answerWrong,
      ),
    };

    final icon = switch (state) {
      SongOptionState.correct => const Icon(Icons.check_circle_rounded, color: AppColors.answerCorrect, size: 22),
      SongOptionState.wrong => const Icon(Icons.cancel_rounded, color: AppColors.answerWrong, size: 22),
      _ => null,
    };

    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: border, width: state == SongOptionState.defaultState ? 1 : 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w500, color: colors.textPrimary),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: icon ?? const SizedBox.shrink(),
          ),
        ],
      ),
    );

    final pressable = PressableScale(onTap: onTap, child: tile);

    return switch (state) {
      SongOptionState.correct => pressable
          .animate(key: ValueKey(state))
          .scaleXY(begin: 1, end: 1.025, duration: 150.ms, curve: Curves.easeOut)
          .then()
          .scaleXY(begin: 1.025, end: 1, duration: 150.ms),
      SongOptionState.wrong => pressable.animate(key: ValueKey(state)).shakeX(hz: 5, amount: 4, duration: 350.ms),
      _ => pressable,
    };
  }
}
