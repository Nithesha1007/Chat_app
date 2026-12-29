import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

/// Allowed color exception for 2D Room avatars (skin, hair, outfits).
class AvatarPalette {
  AvatarPalette._();

  static const List<Color> skinTones = [
    Color(0xFFF7D7C4),
    Color(0xFFEAC0A2),
    Color(0xFFD19A72),
    Color(0xFFA96E4B),
    Color(0xFF7B4B32),
    Color(0xFF523121),
  ];

  static const List<Color> hairColors = [
    Color(0xFF231F20),
    Color(0xFF4A3123),
    Color(0xFF8B5A2B),
    Color(0xFFD4A359),
    Color(0xFF9E3B3B),
    AppColors.lavenderDark,
  ];

  static const List<Color> outfitColors = [
    AppColors.lavender,
    AppColors.lavenderDark,
    AppColors.tan,
    AppColors.tanDark,
    Color(0xFF5E8B7E),
    Color(0xFFD97D7D),
    Color(0xFF5B7BA6),
  ];

  static Color skinAt(int i) => skinTones[i.clamp(0, skinTones.length - 1)];
  static Color hairAt(int i) => hairColors[i.clamp(0, hairColors.length - 1)];
  static Color outfitAt(int i) =>
      outfitColors[i.clamp(0, outfitColors.length - 1)];
}
