import 'package:flutter/material.dart';

class WallpaperOption {
  const WallpaperOption(this.name, this.color, this.darkColor);
  final String name;
  final Color color;
  final Color darkColor;
}

class ChatWallpapers {
  ChatWallpapers._();

  static const options = [
    WallpaperOption('Cream', Color(0xFFF8F3E9), Color(0xFF1F1A28)),
    WallpaperOption('Lavender mist', Color(0xFFEFE9F5), Color(0xFF241E2E)),
    WallpaperOption('Sand', Color(0xFFEFE4D3), Color(0xFF26201D)),
    WallpaperOption('Soft white', Color(0xFFFBF8F2), Color(0xFF191620)),
  ];

  static Color colorAt(int index, [Brightness brightness = Brightness.light]) {
    final option = options[index.clamp(0, options.length - 1)];
    return brightness == Brightness.dark ? option.darkColor : option.color;
  }
}
