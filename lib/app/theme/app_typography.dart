import 'package:flutter/material.dart';
import 'app_colors.dart';


/// Inter for UI text, Fraunces (a soft serif) for display text, headlines
/// and scores — the same pairing as the website. Bundled in assets/fonts.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';
  static const String displayFamily = 'Fraunces';

  static const TextStyle displayLarge = TextStyle(
    fontFamily: displayFamily,
    fontSize: 40,
    fontWeight: FontWeight.w600,
    height: 1.1,
    letterSpacing: -0.8,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.6,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: displayFamily,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.3,
  );

  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.1,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.1,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Large numeric display for score/points counters. Gold is a brand
  /// constant, not a themed color, so it's the one style that keeps an
  /// explicit color in both modes.
  static const TextStyle scoreDisplay = TextStyle(
    fontFamily: displayFamily,
    fontSize: 52,
    fontWeight: FontWeight.w600,
    height: 1.1,
    color: AppColors.scoreGold,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Monospaced-feel timer/countdown text (mm:ss).
  static const TextStyle timer = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
