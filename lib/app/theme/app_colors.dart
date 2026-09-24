import 'package:flutter/material.dart';

/// Brand and semantic colors — identical in light and dark mode. Anything
/// that *does* change between themes (surfaces, text, dividers) lives in
/// [AppSurfaceColors] instead, since a `ThemeExtension` is what actually
/// swaps per-brightness; these stay plain consts.
abstract final class AppColors {
  static const Color primary = Color(0xFF1ED760); // Spotify-adjacent green
  static const Color primaryVariant = Color(0xFF17A94C);
  static const Color secondary = Color(0xFFB388FF);

  static const Color success = Color(0xFF1ED760);
  static const Color error = Color(0xFFFF5252);
  static const Color warning = Color(0xFFFFB84D);
  static const Color info = Color(0xFF4DA6FF);

  // Quiz answer states
  static const Color answerCorrect = Color(0xFF1ED760);
  static const Color answerWrong = Color(0xFFFF5252);

  // Streak / score accents
  static const Color streakFlame = Color(0xFFFF9C41);
  static const Color scoreGold = Color(0xFFFFD54F);
}
