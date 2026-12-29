import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

class NamedRoomTheme {
  const NamedRoomTheme({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.wallLeft,
    required this.wallRight,
    required this.floorA,
    required this.floorB,
    required this.rim,
    required this.accent,
  });

  final String id;
  final String name;
  final String subtitle;
  final Color wallLeft;
  final Color wallRight;
  final Color floorA;
  final Color floorB;
  final Color rim;
  final Color accent;
}

/// All colors for the Rooms UI & dark cards, derived from AppColors via Color.lerp.
class RoomsPalette {
  RoomsPalette._();

  static final Color deepNight = Color.lerp(AppColors.ink, Colors.black, 0.38)!;
  static final Color cardDarkTop =
      Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.14)!;
  static final Color cardDarkBottom =
      Color.lerp(AppColors.ink, Colors.black, 0.25)!;
  static final Color cardBorder = AppColors.lavender.withValues(alpha: 0.25);
  static final Color lavenderGlow = AppColors.lavender.withValues(alpha: 0.16);
  static final Color skeletonBase =
      Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.22)!;

  static final List<NamedRoomTheme> themes = [
    NamedRoomTheme(
      id: 'midnight_lounge',
      name: 'Midnight Lounge',
      subtitle: 'Deep plum walls with soft lavender glow',
      wallLeft: Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.35)!,
      wallRight: Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.22)!,
      floorA: Color.lerp(AppColors.ink, AppColors.tanDark, 0.30)!,
      floorB: Color.lerp(AppColors.ink, AppColors.tanDark, 0.20)!,
      rim: Color.lerp(AppColors.ink, Colors.black, 0.35)!,
      accent: AppColors.lavender,
    ),
    NamedRoomTheme(
      id: 'cozy_cabin',
      name: 'Cozy Cabin',
      subtitle: 'Warm timber planks and amber hearth',
      wallLeft: Color.lerp(AppColors.ink, AppColors.tanDark, 0.45)!,
      wallRight: Color.lerp(AppColors.ink, AppColors.tanDark, 0.32)!,
      floorA: Color.lerp(AppColors.tanDark, AppColors.ink, 0.35)!,
      floorB: Color.lerp(AppColors.tanDark, AppColors.ink, 0.48)!,
      rim: Color.lerp(AppColors.tanDark, Colors.black, 0.50)!,
      accent: AppColors.cream,
    ),
    NamedRoomTheme(
      id: 'neon_arcade',
      name: 'Neon Arcade',
      subtitle: 'Dark grid floor with pulsing violet strips',
      wallLeft: Color.lerp(AppColors.ink, Colors.black, 0.32)!,
      wallRight: Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.18)!,
      floorA: Color.lerp(AppColors.ink, Colors.black, 0.22)!,
      floorB: Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.24)!,
      rim: AppColors.lavenderDark,
      accent: AppColors.lavender,
    ),
    NamedRoomTheme(
      id: 'sunset_loft',
      name: 'Sunset Loft',
      subtitle: 'Dusk mauve walls with warm cream highlights',
      wallLeft: Color.lerp(AppColors.lavenderDark, AppColors.tanDark, 0.35)!,
      wallRight: Color.lerp(AppColors.lavenderDark, AppColors.ink, 0.40)!,
      floorA: Color.lerp(AppColors.tan, AppColors.ink, 0.42)!,
      floorB: Color.lerp(AppColors.tanDark, AppColors.ink, 0.52)!,
      rim: Color.lerp(AppColors.ink, AppColors.tanDark, 0.25)!,
      accent: AppColors.creamDark,
    ),
    NamedRoomTheme(
      id: 'moon_garden',
      name: 'Moon Garden',
      subtitle: 'Starlit lavender patio with soft moss',
      wallLeft: Color.lerp(AppColors.ink, AppColors.lavender, 0.22)!,
      wallRight: Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.30)!,
      floorA: Color.lerp(AppColors.ink, AppColors.online, 0.16)!,
      floorB: Color.lerp(AppColors.ink, AppColors.online, 0.10)!,
      rim: Color.lerp(AppColors.ink, Colors.black, 0.30)!,
      accent: AppColors.lavenderLight,
    ),
    NamedRoomTheme(
      id: 'ocean_deep',
      name: 'Ocean Deep',
      subtitle: 'Calm midnight indigo with cool mist',
      wallLeft: Color.lerp(AppColors.ink, AppColors.lavenderDark, 0.28)!,
      wallRight: Color.lerp(AppColors.ink, Colors.black, 0.28)!,
      floorA: Color.lerp(AppColors.ink, AppColors.lavenderLight, 0.16)!,
      floorB: Color.lerp(AppColors.ink, AppColors.lavender, 0.12)!,
      rim: Color.lerp(AppColors.ink, Colors.black, 0.42)!,
      accent: AppColors.cream,
    ),
  ];

  static NamedRoomTheme themeAt(int index) =>
      themes[index.clamp(0, themes.length - 1) % themes.length];
}
