import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

enum SoftBlobVariant { welcome, slide0, slide1, slide2, empty }

class SoftBlobs extends StatelessWidget {
  const SoftBlobs({
    super.key,
    this.variant = SoftBlobVariant.welcome,
    this.height = 240,
  });

  final SoftBlobVariant variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _SoftBlobsPainter(variant),
      ),
    );
  }
}

class _SoftBlobsPainter extends CustomPainter {
  _SoftBlobsPainter(this.variant);
  final SoftBlobVariant variant;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (variant) {
      case SoftBlobVariant.welcome:
        _drawBlob(
          canvas,
          Offset(w * 0.25, h * 0.38),
          h * 0.26,
          [AppColors.lavenderLight, AppColors.lavender],
        );
        _drawPill(
          canvas,
          Offset(w * 0.72, h * 0.34),
          w * 0.24,
          h * 0.18,
          -0.28,
          [AppColors.cream, AppColors.creamDark],
        );
        _drawTorus(
          canvas,
          Offset(w * 0.56, h * 0.68),
          h * 0.20,
          [AppColors.tan, AppColors.lavender],
        );
      case SoftBlobVariant.slide0:
        _drawTorus(
          canvas,
          Offset(w * 0.36, h * 0.42),
          h * 0.28,
          [AppColors.lavenderLight, AppColors.lavender],
        );
        _drawPill(
          canvas,
          Offset(w * 0.68, h * 0.58),
          w * 0.28,
          h * 0.18,
          0.32,
          [AppColors.cream, AppColors.tan],
        );
      case SoftBlobVariant.slide1:
        _drawPill(
          canvas,
          Offset(w * 0.34, h * 0.36),
          w * 0.30,
          h * 0.20,
          -0.25,
          [AppColors.cream, AppColors.creamDark],
        );
        _drawBlob(
          canvas,
          Offset(w * 0.66, h * 0.56),
          h * 0.28,
          [AppColors.lavender, AppColors.tan],
        );
      case SoftBlobVariant.slide2:
        _drawBlob(
          canvas,
          Offset(w * 0.32, h * 0.54),
          h * 0.22,
          [AppColors.cream, AppColors.tan],
        );
        _drawTorus(
          canvas,
          Offset(w * 0.62, h * 0.40),
          h * 0.29,
          [AppColors.lavenderLight, AppColors.lavender],
        );
      case SoftBlobVariant.empty:
        _drawTorus(
          canvas,
          Offset(w * 0.46, h * 0.48),
          h * 0.26,
          [AppColors.lavenderLight, AppColors.lavender],
        );
        _drawBlob(
          canvas,
          Offset(w * 0.64, h * 0.38),
          h * 0.15,
          [AppColors.creamDark, AppColors.tan],
        );
    }
  }

  void _drawBlob(Canvas canvas, Offset center, double radius, List<Color> colors) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect);
    canvas.drawCircle(center, radius, paint);
  }

  void _drawTorus(Canvas canvas, Offset center, double radius, List<Color> colors) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.42
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect);
    canvas.drawCircle(center, radius * 0.72, paint);
  }

  void _drawPill(
    Canvas canvas,
    Offset center,
    double width,
    double height,
    double angle,
    List<Color> colors,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final rect = Rect.fromCenter(center: Offset.zero, width: width, height: height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(math.min(width, height) / 2));
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SoftBlobsPainter old) => old.variant != variant;
}
