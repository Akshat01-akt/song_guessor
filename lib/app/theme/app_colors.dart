import 'package:flutter/material.dart';

/// Brand and semantic colors — identical in light and dark mode. Anything
/// that *does* change between themes (surfaces, text, dividers) lives in
/// [AppSurfaceColors] instead, since a `ThemeExtension` is what actually
/// swaps per-brightness; these stay plain consts.
abstract final class AppColors {
  // Muted palette shared with the website (website/src/app/globals.css):
  // sage primary, warm neutrals, desaturated accents. Mid-tone values so
  // each reads on both the light and the dark background.
  static const Color primary = Color(0xFF6E917A); // sage
  static const Color primaryVariant = Color(0xFF587A64);
  static const Color secondary = Color(0xFF9A84A8); // mauve

  static const Color success = Color(0xFF6FA07F);
  static const Color error = Color(0xFFC4776E);
  static const Color warning = Color(0xFFC49A5A);
  static const Color info = Color(0xFF6F8BAE);

  // Quiz answer states
  static const Color answerCorrect = Color(0xFF6FA07F);
  static const Color answerWrong = Color(0xFFC4776E);

  // Streak / score accents
  static const Color streakFlame = Color(0xFFC47A5C); // terracotta
  static const Color scoreGold = Color(0xFFC9A45C); // antique gold

  /// Text/icons on a filled accent (primary buttons, mode tiles).
  static const Color onAccent = Color(0xFF141516);
}
