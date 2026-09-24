import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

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
      child: const CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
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
          const AppLoader(size: 32),
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(message!, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
