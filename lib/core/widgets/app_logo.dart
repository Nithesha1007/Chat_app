import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.lavender,
        border: Border.all(color: AppColors.tan, width: size * 0.05),
      ),
      child: Icon(Icons.chat_bubble_rounded, size: size * 0.46, color: AppColors.ink),
    );
  }
}
