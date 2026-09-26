import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_button.dart';

/// Covers the error/offline/unauthorized/audio-unavailable states — pass a
/// different [icon]/[message]/[retryLabel] per case rather than building a
/// new widget for each.
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.message,
    this.icon = Icons.error_outline,
    this.retryLabel = 'Retry',
    this.onRetry,
  });

  const AppErrorState.offline({super.key, this.onRetry})
    : message = "You're offline. Check your connection and try again.",
      icon = Icons.wifi_off,
      retryLabel = 'Retry';

  const AppErrorState.unauthorized({super.key, this.onRetry})
    : message = 'Your session has expired. Please log in again.',
      icon = Icons.lock_outline,
      retryLabel = 'Log in';

  const AppErrorState.audioUnavailable({super.key, this.onRetry})
    : message = "This clip isn't available right now.",
      icon = Icons.music_off,
      retryLabel = 'Skip';

  final String message;
  final IconData icon;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 72,
              width: 72,
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: AppColors.error),
            ).animate().fadeIn(duration: 250.ms).scaleXY(begin: 0.9, end: 1, curve: Curves.easeOut),
            const SizedBox(height: AppSpacing.lg),
            Text(message, textAlign: TextAlign.center, style: AppTypography.bodyMedium)
                .animate()
                .fadeIn(delay: 80.ms, duration: 250.ms),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: retryLabel,
                fullWidth: false,
                variant: AppButtonVariant.outline,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
