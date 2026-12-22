import 'package:flutter/material.dart';

class BubbleColorOption {
  const BubbleColorOption(this.name, this.light, this.dark);
  final String name;
  final Color light;
  final Color dark;
}

class BubbleColors {
  BubbleColors._();

  static const options = [
    BubbleColorOption('Light lavender', Color(0xFFE6DFEE), Color(0xFF473B59)),
    BubbleColorOption('Lavender', Color(0xFFB5A7C6), Color(0xFF5D4C74)),
    BubbleColorOption('Tan', Color(0xFFCDBBA3), Color(0xFF6B5B47)),
    BubbleColorOption('Dusty mauve', Color(0xFFC9A6B8), Color(0xFF6E4B5E)),
  ];

  static Color colorAt(int index, [Brightness brightness = Brightness.light]) {
    final option = options[index.clamp(0, options.length - 1)];
    return brightness == Brightness.dark ? option.dark : option.light;
  }
}
