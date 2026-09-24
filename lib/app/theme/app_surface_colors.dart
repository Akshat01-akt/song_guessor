import 'package:flutter/material.dart';

/// The part of the palette that swaps between light and dark mode —
/// surfaces, text, dividers, and the answer-tile neutral states. Read it
/// via `context.colors` (core/utils/context_extensions.dart), never by
/// instantiating this directly.
class AppSurfaceColors extends ThemeExtension<AppSurfaceColors> {
  const AppSurfaceColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.answerDefault,
    required this.answerSelected,
    required this.overlay,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color answerDefault;
  final Color answerSelected;
  final Color overlay;
  final Color shimmerBase;
  final Color shimmerHighlight;

  static const dark = AppSurfaceColors(
    background: Color(0xFF0B0B0F),
    surface: Color(0xFF16161D),
    surfaceElevated: Color(0xFF1F1F29),
    divider: Color(0xFF2B2B36),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFA0A0AD),
    textDisabled: Color(0xFF5C5C68),
    answerDefault: Color(0xFF1F1F29),
    answerSelected: Color(0xFF2A2A55),
    overlay: Color(0x99000000),
    shimmerBase: Color(0xFF1C1C24),
    shimmerHighlight: Color(0xFF2A2A34),
  );

  static const light = AppSurfaceColors(
    background: Color(0xFFF7F7FA),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF0F0F5),
    divider: Color(0xFFE2E2EA),
    textPrimary: Color(0xFF17171F),
    textSecondary: Color(0xFF5C5C6B),
    textDisabled: Color(0xFFAFAFBC),
    answerDefault: Color(0xFFF0F0F5),
    answerSelected: Color(0xFFE6E0FF),
    overlay: Color(0x66000000),
    shimmerBase: Color(0xFFECECF2),
    shimmerHighlight: Color(0xFFF8F8FB),
  );

  @override
  AppSurfaceColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? answerDefault,
    Color? answerSelected,
    Color? overlay,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return AppSurfaceColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      answerDefault: answerDefault ?? this.answerDefault,
      answerSelected: answerSelected ?? this.answerSelected,
      overlay: overlay ?? this.overlay,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  AppSurfaceColors lerp(ThemeExtension<AppSurfaceColors>? other, double t) {
    if (other is! AppSurfaceColors) return this;
    return AppSurfaceColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      answerDefault: Color.lerp(answerDefault, other.answerDefault, t)!,
      answerSelected: Color.lerp(answerSelected, other.answerSelected, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
    );
  }
}
