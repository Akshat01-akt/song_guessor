import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../utils/context_extensions.dart';
import 'app_button.dart';

/// "Nothing here" state — no search results, empty history, no friends yet.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.music_off,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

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
              decoration: BoxDecoration(color: context.colors.surfaceElevated, shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: context.colors.textSecondary),
            )
                .animate()
                .fadeIn(duration: 300.ms)
                .scaleXY(begin: 0.85, end: 1, curve: Curves.easeOut),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium,
            ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: actionLabel!,
                fullWidth: false,
                onPressed: onAction,
              ).animate().fadeIn(delay: 180.ms, duration: 300.ms),
            ],
          ],
        ),
      ),
    );
  }
}
