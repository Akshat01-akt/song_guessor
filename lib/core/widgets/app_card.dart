import 'package:flutter/material.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../utils/context_extensions.dart';
import 'pressable_scale.dart';

/// Base surface used by every card-shaped widget in the app (quiz cards,
/// song cards, stat tiles). Prefer composing this over hand-rolling a
/// `Container` + `BoxDecoration` in feature code.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = DecoratedBox(
      // Hairline border + a very soft shadow: depth without heavy elevation.
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: colors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: color ?? colors.surface,
        borderRadius: AppRadius.lgRadius,
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
    return onTap == null ? card : PressableScale(onTap: onTap, child: card);
  }
}
