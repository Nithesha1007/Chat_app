import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/features/rooms/presentation/rooms_palette.dart';

/// Isometric room & furniture shades derived strictly from AppColors via Color.lerp.
class RoomPalette {
  RoomPalette._();

  static final Color skyTop = Color.lerp(AppColors.ink, Colors.black, 0.28)!;
  static final Color skyBottom =
      Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.32)!;
  static final Color cloud = AppColors.lavenderLight.withValues(alpha: 0.18);

  static final Color roofFrosting = AppColors.lavender;
  static final Color roofFrostingEdge =
      Color.lerp(AppColors.lavender, AppColors.lavenderDark, 0.35)!;

  static final Color windowGlass =
      Color.lerp(AppColors.lavenderLight, AppColors.ink, 0.45)!;
  static final Color windowHighlight = AppColors.cream;

  static (Color wallL, Color wallR, Color floorA, Color floorB, Color rim)
      themeColors(int index) {
    final t = RoomsPalette.themeAt(index);
    return (t.wallLeft, t.wallRight, t.floorA, t.floorB, t.rim);
  }

  /// 3 shaded faces for isometric prisms (top, left, right).
  static (Color top, Color left, Color right) prismFaces(Color base) => (
        Color.lerp(base, AppColors.surface, 0.14)!,
        base,
        Color.lerp(base, AppColors.ink, 0.22)!,
      );
}
