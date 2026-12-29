import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/features/rooms/avatar_palette.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';

/// Chibi 2.5D character painter: big round head (~55% height), 6 hairstyles,
/// 6 outfits, shoes, blush, blink, expressions, walking/sitting/talking/waving.
class AvatarPainter extends CustomPainter {
  const AvatarPainter({
    required this.config,
    this.breath = 0,
    this.wave = 0,
    this.blink = false,
  });

  final AvatarConfig config;
  final double breath;
  final double wave;
  final bool blink;

  @override
  void paint(Canvas canvas, Size size) {
    final totalH = math.min(size.width, size.height) * 0.72;
    final foot = Offset(size.width / 2, size.height * 0.80);
    drawChibi(
      canvas,
      foot,
      totalH,
      config,
      breath: breath,
      wave: wave,
      blink: blink,
    );
  }

  static void drawChibi(
    Canvas canvas,
    Offset foot,
    double totalH,
    AvatarConfig c, {
    double breath = 0,
    double walkPhase = 0,
    bool isWalking = false,
    bool sitting = false,
    bool talking = false,
    double talkPhase = 0,
    double wave = 0,
    bool blink = false,
    bool facingRight = true,
  }) {
    final skin = AvatarPalette.skinAt(c.skinIndex);
    final hair = AvatarPalette.hairAt(c.hairColorIndex);
    final outfit = AvatarPalette.outfitAt(c.outfitColorIndex);

    final headR = totalH * 0.275; // head diameter ~55% of totalH
    final bodyH = totalH * 0.28;
    final legH = totalH * 0.16;
    final breathDy = math.sin(breath * math.pi * 2) * (totalH * 0.015);
    final sitDrop = sitting ? totalH * 0.10 : 0.0;
    final walkBounce = isWalking ? -math.sin(walkPhase).abs() * totalH * 0.05 : 0.0;

    // Soft shadow ellipse under feet
    canvas.drawOval(
      Rect.fromCenter(
        center: foot + Offset(0, totalH * 0.02),
        width: headR * 1.45,
        height: headR * 0.45,
      ),
      Paint()..color = AppColors.ink.withValues(alpha: 0.20),
    );

    final hipY = foot.dy - legH + sitDrop + walkBounce + breathDy;

    // Legs & shoes
    final leftSwing = isWalking ? math.sin(walkPhase) * totalH * 0.06 : 0.0;
    final rightSwing = isWalking ? -math.sin(walkPhase) * totalH * 0.06 : 0.0;
    final legPaint = Paint()..color = Color.lerp(AppColors.ink, outfit, 0.35)!;
    final shoePaint = Paint()..color = AppColors.ink;

    if (sitting) {
      // Tucked legs forward
      for (final dx in [-headR * 0.26, headR * 0.26]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(foot.dx + dx, hipY + legH * 0.4),
              width: headR * 0.30,
              height: legH * 0.65,
            ),
            Radius.circular(headR * 0.15),
          ),
          legPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(foot.dx + dx, hipY + legH * 0.72),
            width: headR * 0.34,
            height: headR * 0.20,
          ),
          shoePaint,
        );
      }
    } else {
      for (final (dx, swing) in [
        (-headR * 0.25, leftSwing),
        (headR * 0.25, rightSwing),
      ]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              foot.dx + dx - headR * 0.13,
              hipY,
              headR * 0.26,
              legH + swing,
            ),
            Radius.circular(headR * 0.12),
          ),
          legPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(foot.dx + dx, foot.dy + swing),
            width: headR * 0.34,
            height: headR * 0.18,
          ),
          shoePaint,
        );
      }
    }

    // Back hair (long / ponytail / twin buns behind head)
    final headCenter = Offset(foot.dx, hipY - bodyH - headR * 0.84);
    final hairPaint = Paint()..color = hair;
    final hairHi = Paint()
      ..color = Color.lerp(hair, AppColors.surface, 0.25)!;

    if (c.hairStyle % 6 == 5) {
      // Long hair behind shoulders
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: headCenter + Offset(0, headR * 0.45),
            width: headR * 2.15,
            height: headR * 1.9,
          ),
          Radius.circular(headR * 0.9),
        ),
        hairPaint,
      );
    } else if (c.hairStyle % 6 == 1) {
      // Ponytail
      final dir = facingRight ? -1.0 : 1.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: headCenter + Offset(dir * headR * 0.95, headR * 0.15),
          width: headR * 0.72,
          height: headR * 1.15,
        ),
        hairPaint,
      );
    } else if (c.hairStyle % 6 == 2) {
      // Twin buns
      canvas.drawCircle(
        headCenter + Offset(-headR * 0.82, -headR * 0.65),
        headR * 0.38,
        hairPaint,
      );
      canvas.drawCircle(
        headCenter + Offset(headR * 0.82, -headR * 0.65),
        headR * 0.38,
        hairPaint,
      );
    }

    // Body / 6 outfits (0 hoodie, 1 dress, 2 shirt, 3 overalls, 4 sweater, 5 kurta)
    final bodyCenter = Offset(foot.dx, hipY - bodyH * 0.5);
    final outfitPaint = Paint()..color = outfit;
    final outfitStyle = c.outfitStyle % 6;

    if (outfitStyle == 1) {
      // Dress (flared A-line)
      final dress = Path()
        ..moveTo(bodyCenter.dx - headR * 0.45, bodyCenter.dy - bodyH * 0.5)
        ..lineTo(bodyCenter.dx + headR * 0.45, bodyCenter.dy - bodyH * 0.5)
        ..lineTo(bodyCenter.dx + headR * 0.75, hipY + legH * 0.18)
        ..lineTo(bodyCenter.dx - headR * 0.75, hipY + legH * 0.18)
        ..close();
      canvas.drawPath(dress, outfitPaint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: bodyCenter,
            width: headR * 1.18,
            height: outfitStyle == 5 ? bodyH * 1.22 : bodyH,
          ),
          Radius.circular(headR * 0.42),
        ),
        outfitPaint,
      );
      if (outfitStyle == 0) {
        // Hoodie pocket + strings
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: bodyCenter + Offset(0, bodyH * 0.18),
              width: headR * 0.6,
              height: bodyH * 0.3,
            ),
            Radius.circular(headR * 0.12),
          ),
          Paint()..color = Color.lerp(outfit, AppColors.ink, 0.14)!,
        );
      } else if (outfitStyle == 3) {
        // Overalls straps
        final strap = Paint()..color = AppColors.cream.withValues(alpha: 0.7);
        canvas.drawRect(
          Rect.fromLTWH(
            bodyCenter.dx - headR * 0.35,
            bodyCenter.dy - bodyH * 0.45,
            headR * 0.16,
            bodyH * 0.6,
          ),
          strap,
        );
        canvas.drawRect(
          Rect.fromLTWH(
            bodyCenter.dx + headR * 0.19,
            bodyCenter.dy - bodyH * 0.45,
            headR * 0.16,
            bodyH * 0.6,
          ),
          strap,
        );
      } else if (outfitStyle == 4 || outfitStyle == 2) {
        // Collar / sweater trim
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: bodyCenter + Offset(0, -bodyH * 0.38),
              width: headR * 0.52,
              height: bodyH * 0.22,
            ),
            Radius.circular(headR * 0.12),
          ),
          Paint()..color = AppColors.cream.withValues(alpha: 0.8),
        );
      }
    }

    // Arms (left arm + waving right arm)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: bodyCenter + Offset(-headR * 0.66, 0),
          width: headR * 0.24,
          height: bodyH * 0.68,
        ),
        Radius.circular(headR * 0.12),
      ),
      outfitPaint,
    );
    final waveAngle = wave > 0 ? -0.9 - math.sin(wave * math.pi * 4) * 0.55 : 0.18;
    canvas.save();
    canvas.translate(
      bodyCenter.dx + headR * 0.62,
      bodyCenter.dy - bodyH * 0.26,
    );
    canvas.rotate(waveAngle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-headR * 0.11, 0, headR * 0.24, bodyH * 0.65),
        Radius.circular(headR * 0.12),
      ),
      outfitPaint,
    );
    canvas.drawCircle(
      Offset(0, bodyH * 0.65),
      headR * 0.14,
      Paint()..color = skin,
    );
    canvas.restore();

    // Big round chibi head
    canvas.drawCircle(headCenter, headR, Paint()..color = skin);

    // Cheeks blush
    final blushP = Paint()
      ..color = AppColors.error.withValues(alpha: 0.20);
    canvas.drawOval(
      Rect.fromCenter(
        center: headCenter + Offset(-headR * 0.48, headR * 0.20),
        width: headR * 0.30,
        height: headR * 0.16,
      ),
      blushP,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: headCenter + Offset(headR * 0.48, headR * 0.20),
        width: headR * 0.30,
        height: headR * 0.16,
      ),
      blushP,
    );

    // Front hair (0 bob, 1 ponytail bangs, 2 twin buns bangs, 3 spiky, 4 curly, 5 long bangs)
    switch (c.hairStyle % 6) {
      case 0: // Bob
        canvas.drawArc(
          Rect.fromCircle(center: headCenter, radius: headR * 1.05),
          math.pi * 0.80,
          math.pi * 1.40,
          true,
          hairPaint,
        );
      case 3: // Short spiky
        final path = Path()
          ..moveTo(headCenter.dx - headR * 0.96, headCenter.dy - headR * 0.1)
          ..lineTo(headCenter.dx - headR * 0.60, headCenter.dy - headR * 1.15)
          ..lineTo(headCenter.dx - headR * 0.15, headCenter.dy - headR * 0.88)
          ..lineTo(headCenter.dx + headR * 0.20, headCenter.dy - headR * 1.22)
          ..lineTo(headCenter.dx + headR * 0.68, headCenter.dy - headR * 1.02)
          ..lineTo(headCenter.dx + headR * 0.96, headCenter.dy - headR * 0.1)
          ..close();
        canvas.drawPath(path, hairPaint);
      case 4: // Curly
        for (int i = -2; i <= 2; i++) {
          canvas.drawCircle(
            headCenter +
                Offset(i * headR * 0.36, -headR * 0.82 + i.abs() * headR * 0.12),
            headR * 0.38,
            hairPaint,
          );
        }
      default: // Soft bangs
        canvas.drawArc(
          Rect.fromCircle(center: headCenter, radius: headR * 1.04),
          math.pi * 0.95,
          math.pi * 1.10,
          true,
          hairPaint,
        );
    }
    canvas.drawArc(
      Rect.fromCircle(center: headCenter, radius: headR * 0.78),
      math.pi * 1.15,
      math.pi * 0.45,
      false,
      hairHi
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, headR * 0.08)
        ..strokeCap = StrokeCap.round,
    );

    // Eyes (with highlight + blink)
    final leftEye = headCenter + Offset(-headR * 0.30, headR * 0.04);
    final rightEye = headCenter + Offset(headR * 0.30, headR * 0.04);
    if (blink || c.expression == AvatarExpression.sleepy) {
      final p = Paint()
        ..color = AppColors.ink
        ..strokeWidth = math.max(1.5, headR * 0.08)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        leftEye + Offset(-headR * 0.12, 0),
        leftEye + Offset(headR * 0.12, 0),
        p,
      );
      canvas.drawLine(
        rightEye + Offset(-headR * 0.12, 0),
        rightEye + Offset(headR * 0.12, 0),
        p,
      );
    } else if (c.expression == AvatarExpression.cool) {
      final sp = Paint()..color = AppColors.ink;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: leftEye, width: headR * 0.42, height: headR * 0.28),
          Radius.circular(headR * 0.07),
        ),
        sp,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: rightEye, width: headR * 0.42, height: headR * 0.28),
          Radius.circular(headR * 0.07),
        ),
        sp,
      );
      canvas.drawLine(
        leftEye + Offset(headR * 0.2, 0),
        rightEye + Offset(-headR * 0.2, 0),
        Paint()
          ..color = AppColors.ink
          ..strokeWidth = math.max(1.5, headR * 0.06),
      );
    } else {
      final ep = Paint()..color = AppColors.ink;
      final hp = Paint()..color = AppColors.surface;
      for (final eye in [leftEye, rightEye]) {
        canvas.drawCircle(eye, headR * 0.125, ep);
        canvas.drawCircle(
          eye + Offset(-headR * 0.04, -headR * 0.04),
          headR * 0.045,
          hp,
        );
      }
    }

    // Mouth (talking animates open/close)
    final mouthCenter = headCenter + Offset(0, headR * 0.34);
    final mouthPaint = Paint()
      ..color = AppColors.ink
      ..strokeWidth = math.max(1.5, headR * 0.08)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (talking && math.sin(talkPhase * math.pi * 6) > 0) {
      canvas.drawOval(
        Rect.fromCenter(
          center: mouthCenter,
          width: headR * 0.24,
          height: headR * 0.20,
        ),
        Paint()..color = AppColors.ink,
      );
    } else {
      switch (c.expression) {
        case AvatarExpression.happy:
        case AvatarExpression.cool:
          canvas.drawArc(
            Rect.fromCenter(
              center: mouthCenter,
              width: headR * 0.30,
              height: headR * 0.18,
            ),
            0.15,
            math.pi - 0.3,
            false,
            mouthPaint,
          );
        case AvatarExpression.laugh:
          canvas.drawArc(
            Rect.fromCenter(
              center: mouthCenter,
              width: headR * 0.38,
              height: headR * 0.26,
            ),
            0,
            math.pi,
            true,
            Paint()..color = AppColors.ink,
          );
        case AvatarExpression.wow:
          canvas.drawCircle(
            mouthCenter,
            headR * 0.10,
            Paint()..color = AppColors.ink,
          );
        case AvatarExpression.sleepy:
          canvas.drawLine(
            mouthCenter + Offset(-headR * 0.08, 0),
            mouthCenter + Offset(headR * 0.08, 0),
            mouthPaint,
          );
      }
    }

    // Accessories
    if (c.accessory == AvatarAccessory.glasses &&
        c.expression != AvatarExpression.cool) {
      final gp = Paint()
        ..color = AppColors.ink
        ..strokeWidth = math.max(1.4, headR * 0.06)
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(leftEye, headR * 0.20, gp);
      canvas.drawCircle(rightEye, headR * 0.20, gp);
      canvas.drawLine(
        leftEye + Offset(headR * 0.20, 0),
        rightEye + Offset(-headR * 0.20, 0),
        gp,
      );
    } else if (c.accessory == AvatarAccessory.hat) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: headCenter + Offset(0, -headR * 0.90),
            width: headR * 1.25,
            height: headR * 0.42,
          ),
          Radius.circular(headR * 0.18),
        ),
        Paint()..color = AppColors.lavenderDark,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: headCenter + Offset(0, -headR * 0.72),
            width: headR * 1.75,
            height: headR * 0.18,
          ),
          Radius.circular(headR * 0.09),
        ),
        Paint()..color = AppColors.ink,
      );
    } else if (c.accessory == AvatarAccessory.headphones) {
      final hp = Paint()
        ..color = AppColors.lavender
        ..strokeWidth = math.max(2.0, headR * 0.12)
        ..style = PaintingStyle.stroke;
      canvas.drawArc(
        Rect.fromCircle(center: headCenter, radius: headR * 1.04),
        math.pi,
        math.pi,
        false,
        hp,
      );
      canvas.drawCircle(
        headCenter + Offset(-headR * 1.0, 0),
        headR * 0.22,
        Paint()..color = AppColors.lavenderDark,
      );
      canvas.drawCircle(
        headCenter + Offset(headR * 1.0, 0),
        headR * 0.22,
        Paint()..color = AppColors.lavenderDark,
      );
    } else if (c.accessory == AvatarAccessory.bow) {
      final bowCenter = headCenter + Offset(headR * 0.52, -headR * 0.85);
      final bp = Paint()..color = AppColors.lavender;
      canvas.drawOval(
        Rect.fromCenter(
          center: bowCenter + Offset(-headR * 0.16, 0),
          width: headR * 0.30,
          height: headR * 0.20,
        ),
        bp,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: bowCenter + Offset(headR * 0.16, 0),
          width: headR * 0.30,
          height: headR * 0.20,
        ),
        bp,
      );
      canvas.drawCircle(
        bowCenter,
        headR * 0.09,
        Paint()..color = AppColors.lavenderDark,
      );
    }
  }

  @override
  bool shouldRepaint(AvatarPainter old) =>
      old.config != config ||
      old.breath != breath ||
      old.wave != wave ||
      old.blink != blink;
}
