import 'dart:ui';
import 'package:flutter/material.dart';
import '../../app/theme/theme.dart';
import '../utils/context_extensions.dart';
import 'app_loader.dart';

/// Shows a standard confirm/cancel dialog and resolves to `true` if the
/// user confirmed. Use for destructive or hard-to-undo actions (leave quiz,
/// delete playlist, log out). [icon]/[accentColor] theme the badge and
/// confirm button; [content] goes between the message and the buttons.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool isDestructive = false,
  IconData? icon,
  Color? accentColor,
  Widget? content,
  bool barrierDismissible = true,
}) async {
  final accent = accentColor ?? (isDestructive ? AppColors.error : AppColors.primary);
  final result = await _showAnimatedDialog<bool>(
    context,
    barrierDismissible: barrierDismissible,
    builder: (context) => _DialogCard(
      accent: accent,
      icon: icon ?? (isDestructive ? Icons.warning_amber_rounded : Icons.help_outline_rounded),
      title: title,
      message: message,
      content: content,
      actions: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelLabel),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _AccentButton(
            label: confirmLabel,
            color: accent,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Simple single-action informational dialog (e.g. "Playlist imported").
Future<void> showAppInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
  String actionLabel = 'OK',
  IconData icon = Icons.check_circle_outline_rounded,
  Color accentColor = AppColors.primary,
}) {
  return _showAnimatedDialog<void>(
    context,
    builder: (context) => _DialogCard(
      accent: accentColor,
      icon: icon,
      title: title,
      message: message,
      actions: [
        Expanded(
          child: _AccentButton(
            label: actionLabel,
            color: accentColor,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    ),
  );
}

/// Non-dismissible "working on it" dialog. The caller closes it with
/// `Navigator.of(context, rootNavigator: true).pop()` once the work is done.
void showAppLoadingDialog(BuildContext context, {String? message}) {
  _showAnimatedDialog<void>(
    context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: context.colors.surface,
          borderRadius: AppRadius.xlRadius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLoader(size: 36),
                if (message != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(message, style: context.textTheme.bodyMedium, textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Blurred backdrop + scale/fade entrance shared by every dialog above.
Future<T?> _showAnimatedDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6 * animation.value, sigmaY: 6 * animation.value),
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: Tween(begin: 0.88, end: 1.0).animate(curved), child: child),
        ),
      );
    },
  );
}

class _DialogCard extends StatelessWidget {
  const _DialogCard({
    required this.accent,
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
    this.content,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String message;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.lg),
              decoration: BoxDecoration(
                borderRadius: AppRadius.xlRadius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color.alphaBlend(accent.withValues(alpha: 0.12), colors.surface), colors.surface],
                  stops: const [0, 0.55],
                ),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
                boxShadow: [
                  BoxShadow(color: accent.withValues(alpha: 0.18), blurRadius: 40, offset: const Offset(0, 12)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _IconBadge(icon: icon, color: accent),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    title,
                    style: AppTypography.headline.copyWith(color: colors.textPrimary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    message,
                    style: AppTypography.bodyMedium.copyWith(color: colors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  if (content != null) ...[const SizedBox(height: AppSpacing.lg), content!],
                  const SizedBox(height: AppSpacing.xl),
                  Row(children: actions),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.black, 0.25)!],
        ),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 24, offset: const Offset(0, 6))],
      ),
      child: Icon(icon, size: 34, color: _onColor(color)),
    );
  }
}

class _AccentButton extends StatelessWidget {
  const _AccentButton({required this.label, required this.color, required this.onPressed});

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: _onColor(color)),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// Black text on the bright brand accents (green, gold), white on darker ones (red).
Color _onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark ? Colors.white : Colors.black;
