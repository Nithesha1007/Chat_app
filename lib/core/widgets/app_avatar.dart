import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    this.size = 52,
    this.isOnline = false,
    this.isGroup = false,
    this.imagePath,
  });

  final String name;
  final double size;
  final bool isOnline;
  final bool isGroup;
  final String? imagePath;

  static const _palette = [
    AppColors.lavender,
    AppColors.tan,
    Color(0xFFD8CBE3),
    Color(0xFFE2D5C0),
  ];

  ImageProvider? get _image {
    final path = imagePath;
    if (path == null || path.isEmpty || kIsWeb) return null;
    final file = File(path);
    return file.existsSync() ? FileImage(file) : null;
  }

  @override
  Widget build(BuildContext context) {
    final color = _palette[name.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final image = _image;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: size / 2,
            backgroundColor: color,
            backgroundImage: image,
            child: image != null
                ? null
                : isGroup
                    ? Icon(Icons.groups_rounded, size: size * 0.5, color: AppColors.ink)
                    : Text(
                        initial,
                        style: TextStyle(
                          fontSize: size * 0.4,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
          ),
          if (isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.26,
                height: size * 0.26,
                decoration: BoxDecoration(
                  color: AppColors.online,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.palette.background, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
