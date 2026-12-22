import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.bubbleOther,
    required this.bubbleMeDefault,
    required this.danger,
  });

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color bubbleOther;
  final Color bubbleMeDefault;
  final Color danger;

  static const light = AppPalette(
    background: AppColors.cream,
    surface: AppColors.surface,
    surfaceAlt: AppColors.creamDark,
    textPrimary: AppColors.ink,
    textSecondary: AppColors.inkSoft,
    border: AppColors.tan,
    bubbleOther: AppColors.surface,
    bubbleMeDefault: AppColors.lavender,
    danger: AppColors.error,
  );

  static const dark = AppPalette(
    background: Color(0xFF1F1A28),
    surface: Color(0xFF2A2433),
    surfaceAlt: Color(0xFF352D40),
    textPrimary: AppColors.cream,
    textSecondary: Color(0xFFB7AEC4),
    border: AppColors.tan,
    bubbleOther: Color(0xFF2A2433),
    bubbleMeDefault: Color(0xFF5D4C74),
    danger: Color(0xFFE57373),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? bubbleOther,
    Color? bubbleMeDefault,
    Color? danger,
  }) =>
      AppPalette(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        border: border ?? this.border,
        bubbleOther: bubbleOther ?? this.bubbleOther,
        bubbleMeDefault: bubbleMeDefault ?? this.bubbleMeDefault,
        danger: danger ?? this.danger,
      );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      bubbleOther: Color.lerp(bubbleOther, other.bubbleOther, t)!,
      bubbleMeDefault: Color.lerp(bubbleMeDefault, other.bubbleMeDefault, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
