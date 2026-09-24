import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
    final progress = duration.inMilliseconds == 0
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);

    final button = Container(
      height: 64,
      width: 64,
      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
      child: Icon(isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.black, size: 32),
    );

    return Column(
      children: [
        PressableScale(
          onTap: onPlayPause,
          child: isPlaying
              ? button
                    .animate(key: const ValueKey('playing'), onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(begin: 1, end: 1.05, duration: 900.ms, curve: Curves.easeInOut)
              : button,
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: context.colors.divider,
            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(Formatters.duration(position), style: AppTypography.timer),
            Text(Formatters.duration(duration), style: AppTypography.timer),
          ],
        ),
      ],
    );
  }
}
