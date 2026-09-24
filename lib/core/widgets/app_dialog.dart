import 'package:flutter/material.dart';
import 'app_button.dart';

/// Shows a standard confirm/cancel dialog and resolves to `true` if the
/// user confirmed. Use for destructive or hard-to-undo actions (leave quiz,
/// delete playlist, log out).
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        AppButton(
          label: confirmLabel,
          fullWidth: false,
          variant: isDestructive ? AppButtonVariant.outline : AppButtonVariant.primary,
          onPressed: () => Navigator.of(context).pop(true),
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
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        AppButton(
          label: actionLabel,
          fullWidth: false,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
