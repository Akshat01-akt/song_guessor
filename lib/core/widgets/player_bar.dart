import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../utils/context_extensions.dart';
import '../utils/formatters.dart';
import 'pressable_scale.dart';

/// Audio playback control used on the quiz game screen. Stateless — the
/// caller (an `AudioController`/notifier wired to `just_audio`) owns
/// position/duration/playing state and passes them in.
class PlayerBar extends StatelessWidget {
  const PlayerBar({
    super.key,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.onPlayPause,
  });

  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final VoidCallback onPlayPause;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final progress = duration.inMilliseconds == 0
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);

    return Column(
      children: [
        PressableScale(
          onTap: onPlayPause,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              // A soft halo while the clip plays instead of a pulsing button.
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: isPlaying ? 0.35 : 0.0),
                  blurRadius: isPlaying ? 22 : 0,
                  spreadRadius: isPlaying ? 2 : 0,
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(isPlaying),
                color: AppColors.onAccent,
                size: 32,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: const Duration(milliseconds: 100),
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 6,
              backgroundColor: colors.surfaceElevated,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(Formatters.duration(position), style: AppTypography.timer.copyWith(fontSize: 13, color: colors.textSecondary)),
            Text(Formatters.duration(duration), style: AppTypography.timer.copyWith(fontSize: 13, color: colors.textSecondary)),
          ],
        ),
      ],
    );
  }
}
