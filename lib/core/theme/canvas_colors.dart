import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

/// Curated drawing & sticky-note palette that complements Lavender / Cream / Tan.
class CanvasColors {
  CanvasColors._();

  static const List<Color> inkColors = [
    AppColors.ink, // Deep plum-ink
    AppColors.lavenderDark, // Brand lavender dark
    AppColors.tanDark, // Brand tan dark
    Color(0xFF2D6A6A), // Deep teal
    Color(0xFFC0565B), // Warm coral-rose
    Color(0xFF3E5C8A), // Slate indigo
    Color(0xFFB57C2E), // Ochre amber
    Color(0xFF4A7C59), // Sage green
  ];

  static const List<Color> stickyColors = [
    Color(0xFFFFF3C4), // Butter cream
    Color(0xFFE6DFEE), // Soft lavender
    Color(0xFFEFE4D3), // Warm sand
    Color(0xFFDDF0E4), // Mint pastel
    Color(0xFFF9DFDF), // Blush rose
    Color(0xFFDCEAF7), // Sky mist
  ];

  static Color inkAt(int index) =>
      inkColors[index.clamp(0, inkColors.length - 1)];

  static Color stickyAt(int index) =>
      stickyColors[index.clamp(0, stickyColors.length - 1)];
}
