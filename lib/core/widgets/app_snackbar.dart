import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';

class AppSnackBar {
  AppSnackBar._();

  static void show(BuildContext context, String message, {bool isError = false}) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? palette.danger
              : (isDark ? palette.surfaceAlt : AppColors.ink),
        ),
      );
  }
}
