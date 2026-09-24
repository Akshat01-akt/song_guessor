import 'package:flutter/material.dart';
import '../../app/theme/app_surface_colors.dart';

/// Shorthand for the theme lookups every screen ends up writing.
extension BuildContextX on BuildContext {
  ThemeData get theme => Theme.of(this);

  TextTheme get textTheme => theme.textTheme;

  ColorScheme get colorScheme => theme.colorScheme;

  /// The light/dark-aware surface, text and divider palette — see
  /// app/theme/app_surface_colors.dart. Brand colors (AppColors.primary,
  /// streakFlame, etc.) don't need this; they're constants.
  AppSurfaceColors get colors => theme.extension<AppSurfaceColors>()!;

  Size get screenSize => MediaQuery.sizeOf(this);

  EdgeInsets get viewPadding => MediaQuery.viewPaddingOf(this);

  void showSnackBar(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
