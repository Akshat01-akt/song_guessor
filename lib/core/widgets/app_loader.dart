import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../utils/context_extensions.dart';
import 'equalizer_bars.dart';

/// Standard loading indicator. Use [AppLoader.fullScreen] for a whole-screen
/// loading state and the bare constructor when embedding inline (e.g. inside
/// a button or list footer).
class AppLoader extends StatelessWidget {
  const AppLoader({super.key, this.size = 24});

  final double size;

  static Widget fullScreen({String? message}) => _FullScreenLoader(message: message);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size,
      width: size,
      child: const CircularProgressIndicator(strokeWidth: 2.2, strokeCap: StrokeCap.round, color: AppColors.primary),
    );
  }
}

class _FullScreenLoader extends StatelessWidget {
  const _FullScreenLoader({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const EqualizerBars(barCount: 5, height: 30, color: AppColors.primary),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              message!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
