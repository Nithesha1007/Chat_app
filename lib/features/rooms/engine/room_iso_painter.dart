import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/engine/avatar_painter.dart';
import 'package:namma_chat/features/rooms/engine/bfs_pathfinder.dart';
import 'package:namma_chat/features/rooms/engine/iso_projection.dart';
import 'package:namma_chat/features/rooms/engine/room_engine_controller.dart';
import 'package:namma_chat/features/rooms/engine/room_palette.dart';

/// Draws the static cutaway "floating cottage" (sky, clouds, wood floor,
/// back walls, windows, scalloped lavender roof rim, wall decor) into a Canvas.
void paintIsoRoomStatic(
  Canvas canvas,
  Size size,
  RoomEntity room,
  IsoProjection proj, {
  bool editMode = false,
  bool includeSky = true,
}) {
  final (wallL, wallR, floorA, floorB, rimColor) =
      RoomPalette.themeColors(room.themeIndex);

  if (includeSky) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          [RoomPalette.skyTop, RoomPalette.skyBottom],
        ),
    );
    _drawCloudsAndPlatforms(canvas, size);
  }

  final rows = room.gridRows;
  final cols = room.gridCols;
  final s = proj.scale;
  final wallH = 128.0;

  // Floor rim / thick wood base
  final c00 = proj.toScreen(0, 0);
  final cC0 = proj.toScreen(cols.toDouble(), 0);
  final c0R = proj.toScreen(0, rows.toDouble());
  final cCR = proj.toScreen(cols.toDouble(), rows.toDouble());

  // Soft drop shadow under floating cottage
  final shadowPath = Path()
    ..moveTo(c00.dx, c00.dy + 28 * s)
    ..lineTo(cC0.dx, cC0.dy + 28 * s)
    ..lineTo(cCR.dx, cCR.dy + 28 * s)
    ..lineTo(c0R.dx, c0R.dy + 28 * s)
    ..close();
  canvas.drawPath(
    shadowPath,
    Paint()
      ..color = AppColors.ink.withValues(alpha: 0.14)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
  );

  // Left & Right front slab rim
  final slabD = 16.0 * s;
  final leftSlab = Path()
    ..moveTo(c0R.dx, c0R.dy)
    ..lineTo(cCR.dx, cCR.dy)
    ..lineTo(cCR.dx, cCR.dy + slabD)
    ..lineTo(c0R.dx, c0R.dy + slabD)
    ..close();
  canvas.drawPath(leftSlab, Paint()..color = rimColor);

  final rightSlab = Path()
    ..moveTo(cCR.dx, cCR.dy)
    ..lineTo(cC0.dx, cC0.dy)
    ..lineTo(cC0.dx, cC0.dy + slabD)
    ..lineTo(cCR.dx, cCR.dy + slabD)
    ..close();
  canvas.drawPath(
    rightSlab,
    Paint()..color = Color.lerp(rimColor, AppColors.ink, 0.22)!,
  );

  // Wood-plank diamond floor tiles
  for (int x = 0; x < cols; x++) {
    for (int y = 0; y < rows; y++) {
      final p0 = proj.toScreen(x.toDouble(), y.toDouble());
      final p1 = proj.toScreen(x + 1.0, y.toDouble());
      final p2 = proj.toScreen(x + 1.0, y + 1.0);
      final p3 = proj.toScreen(x.toDouble(), y + 1.0);
      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = (x + y).isEven ? floorA : floorB,
      );
      if (editMode) {
        canvas.drawPath(
          path,
          Paint()
            ..color = AppColors.ink.withValues(alpha: 0.10)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }
  }

  // Two back walls (y=0 edge and x=0 edge)
  final t00 = proj.toScreen(0, 0, z: wallH);
  final tC0 = proj.toScreen(cols.toDouble(), 0, z: wallH);
  final t0R = proj.toScreen(0, rows.toDouble(), z: wallH);

  final backLeftWall = Path()
    ..moveTo(c0R.dx, c0R.dy)
    ..lineTo(c00.dx, c00.dy)
    ..lineTo(t00.dx, t00.dy)
    ..lineTo(t0R.dx, t0R.dy)
    ..close();
  canvas.drawPath(backLeftWall, Paint()..color = wallL);

  final backRightWall = Path()
    ..moveTo(c00.dx, c00.dy)
    ..lineTo(cC0.dx, cC0.dy)
    ..lineTo(tC0.dx, tC0.dy)
    ..lineTo(t00.dx, t00.dy)
    ..close();
  canvas.drawPath(backRightWall, Paint()..color = wallR);

  // Windows & type-specific wall details
  if (room.type == RoomType.movie) {
    _drawCinemaCurtainsAndScreen(canvas, proj, wallH);
  } else {
    _drawIsoWindow(canvas, proj, isLeftWall: true, wallH: wallH);
    _drawIsoWindow(canvas, proj, isLeftWall: false, wallH: wallH);
  }

  if (room.type == RoomType.hangout) {
    _drawFairyLights(canvas, proj, wallH);
  } else if (room.type == RoomType.study) {
    _drawWallClock(canvas, proj, 0.0);
  } else if (room.type == RoomType.gaming) {
    _drawNeonWallStrips(canvas, proj, wallH, 0.8);
  }

  // Wall decor (frames / posters)
  _drawWallDecor(canvas, proj, room, wallH);

  // Scalloped lavender "frosting" roof rim along top edge
  _drawScallopedRoofRim(canvas, t0R, t00, tC0, s);
}

void _drawFairyLights(Canvas canvas, IsoProjection proj, double wallH) {
  final s = proj.scale;
  final pStart = proj.toScreen(0.5, 0, z: wallH - 18);
  final pEnd = proj.toScreen(9.5, 0, z: wallH - 18);
  canvas.drawLine(
    pStart,
    pEnd,
    Paint()
      ..color = AppColors.ink.withValues(alpha: 0.45)
      ..strokeWidth = 1.5 * s,
  );
  for (int i = 0; i <= 8; i++) {
    final pt = Offset.lerp(pStart, pEnd, i / 8)! +
        Offset(0, math.sin(i * 0.9) * 5 * s);
    canvas.drawCircle(
      pt,
      7 * s,
      Paint()..color = AppColors.cream.withValues(alpha: 0.25),
    );
    canvas.drawCircle(pt, 3 * s, Paint()..color = AppColors.cream);
  }
}

void _drawWallClock(Canvas canvas, IsoProjection proj, double phase) {
  final c = proj.toScreen(7.5, 0, z: 86);
  final r = 12 * proj.scale;
  canvas.drawCircle(c, r, Paint()..color = AppColors.cream);
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..color = AppColors.tanDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * proj.scale,
  );
  final ang = phase * math.pi * 2;
  canvas.drawLine(
    c,
    c + Offset(math.cos(ang) * r * 0.65, math.sin(ang) * r * 0.65),
    Paint()
      ..color = AppColors.ink
      ..strokeWidth = 1.5 * proj.scale,
  );
}

void _drawNeonWallStrips(
  Canvas canvas,
  IsoProjection proj,
  double wallH,
  double glowAlpha,
) {
  final a = proj.toScreen(1.0, 0, z: wallH - 22);
  final b = proj.toScreen(9.0, 0, z: wallH - 22);
  canvas.drawLine(
    a,
    b,
    Paint()
      ..color = AppColors.lavender.withValues(alpha: glowAlpha)
      ..strokeWidth = 4 * proj.scale
      ..strokeCap = StrokeCap.round,
  );
}

void _drawCinemaCurtainsAndScreen(
  Canvas canvas,
  IsoProjection proj,
  double wallH,
) {
  final s0 = proj.toScreen(2.2, 0, z: 24);
  final s1 = proj.toScreen(7.8, 0, z: 24);
  final s2 = proj.toScreen(7.8, 0, z: wallH - 16);
  final s3 = proj.toScreen(2.2, 0, z: wallH - 16);
  final screen = Path()
    ..moveTo(s0.dx, s0.dy)
    ..lineTo(s1.dx, s1.dy)
    ..lineTo(s2.dx, s2.dy)
    ..lineTo(s3.dx, s3.dy)
    ..close();
  canvas.drawPath(screen, Paint()..color = AppColors.lavenderLight);
  // Curtain sides
  canvas.drawLine(
    s0,
    s3,
    Paint()
      ..color = AppColors.lavenderDark
      ..strokeWidth = 8 * proj.scale,
  );
  canvas.drawLine(
    s1,
    s2,
    Paint()
      ..color = AppColors.lavenderDark
      ..strokeWidth = 8 * proj.scale,
  );
}

void _drawCloudsAndPlatforms(Canvas canvas, Size size) {
  final cp = Paint()..color = RoomPalette.cloud.withValues(alpha: 0.85);
  void cloud(Offset c, double r) {
    canvas.drawCircle(c, r, cp);
    canvas.drawCircle(c + Offset(-r * 0.75, r * 0.2), r * 0.72, cp);
    canvas.drawCircle(c + Offset(r * 0.78, r * 0.22), r * 0.68, cp);
  }

  cloud(Offset(size.width * 0.16, size.height * 0.14), 22);
  cloud(Offset(size.width * 0.84, size.height * 0.18), 26);

  // Small floating rounded platforms
  final plat = Paint()..color = AppColors.lavender.withValues(alpha: 0.35);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.08, size.height * 0.72, 46, 14),
      const Radius.circular(7),
    ),
    plat,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.82, size.height * 0.66, 52, 16),
      const Radius.circular(8),
    ),
    plat,
  );
}

void _drawIsoWindow(
  Canvas canvas,
  IsoProjection proj, {
  required bool isLeftWall,
  required double wallH,
}) {
  final p0 = isLeftWall
      ? proj.toScreen(0, 5.5, z: 42)
      : proj.toScreen(3.5, 0, z: 42);
  final p1 = isLeftWall
      ? proj.toScreen(0, 3.0, z: 42)
      : proj.toScreen(6.0, 0, z: 42);
  final p2 = isLeftWall
      ? proj.toScreen(0, 3.0, z: wallH - 26)
      : proj.toScreen(6.0, 0, z: wallH - 26);
  final p3 = isLeftWall
      ? proj.toScreen(0, 5.5, z: wallH - 26)
      : proj.toScreen(3.5, 0, z: wallH - 26);

  final frame = Path()
    ..moveTo(p0.dx, p0.dy)
    ..lineTo(p1.dx, p1.dy)
    ..lineTo(p2.dx, p2.dy)
    ..lineTo(p3.dx, p3.dy)
    ..close();
  canvas.drawPath(frame, Paint()..color = RoomPalette.windowGlass);
  canvas.drawPath(
    frame,
    Paint()
      ..color = AppColors.tanDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * proj.scale,
  );
  // Lighter reflection stroke
  canvas.drawLine(
    Offset.lerp(p0, p2, 0.25)!,
    Offset.lerp(p0, p2, 0.72)!,
    Paint()
      ..color = RoomPalette.windowHighlight.withValues(alpha: 0.75)
      ..strokeWidth = 2.5 * proj.scale
      ..strokeCap = StrokeCap.round,
  );
}

void _drawWallDecor(
  Canvas canvas,
  IsoProjection proj,
  RoomEntity room,
  double wallH,
) {
  // Small framed picture on right wall
  final a = proj.toScreen(1.2, 0, z: 54);
  final b = proj.toScreen(2.4, 0, z: 54);
  final c = proj.toScreen(2.4, 0, z: 86);
  final d = proj.toScreen(1.2, 0, z: 86);
  final path = Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(c.dx, c.dy)
    ..lineTo(d.dx, d.dy)
    ..close();
  canvas.drawPath(path, Paint()..color = AppColors.lavenderDark);
  canvas.drawPath(
    path,
    Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * proj.scale,
  );
}

void _drawScallopedRoofRim(
  Canvas canvas,
  Offset t0R,
  Offset t00,
  Offset tC0,
  double scale,
) {
  final rimPaint = Paint()
    ..color = RoomPalette.roofFrosting
    ..strokeWidth = 10 * scale
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  canvas.drawLine(t0R, t00, rimPaint);
  canvas.drawLine(t00, tC0, rimPaint);

  final dotPaint = Paint()..color = RoomPalette.roofFrosting;
  void scallops(Offset a, Offset b) {
    const steps = 10;
    for (int i = 0; i <= steps; i++) {
      final pt = Offset.lerp(a, b, i / steps)!;
      canvas.drawCircle(pt + Offset(0, 4 * scale), 6.5 * scale, dotPaint);
    }
  }

  scallops(t0R, t00);
  scallops(t00, tC0);
}

/// Draws a rounded 3-face isometric prism for furniture.
void drawIsoPrism(
  Canvas canvas,
  IsoProjection proj,
  double gx,
  double gy,
  double w,
  double d,
  double h,
  Color baseColor, {
  double zBase = 0,
}) {
  final (topC, leftC, rightC) = RoomPalette.prismFaces(baseColor);

  // Bottom shadow
  final b0 = proj.toScreen(gx, gy, z: zBase);
  final b1 = proj.toScreen(gx + w, gy, z: zBase);
  final b2 = proj.toScreen(gx + w, gy + d, z: zBase);
  final b3 = proj.toScreen(gx, gy + d, z: zBase);

  // Top face
  final t0 = proj.toScreen(gx, gy, z: zBase + h);
  final t1 = proj.toScreen(gx + w, gy, z: zBase + h);
  final t2 = proj.toScreen(gx + w, gy + d, z: zBase + h);
  final t3 = proj.toScreen(gx, gy + d, z: zBase + h);

  // Left visible face (gx -> gx+w at gy+d)
  final leftPath = Path()
    ..moveTo(b3.dx, b3.dy)
    ..lineTo(b2.dx, b2.dy)
    ..lineTo(t2.dx, t2.dy)
    ..lineTo(t3.dx, t3.dy)
    ..close();
  canvas.drawPath(leftPath, Paint()..color = leftC);

  // Right visible face (gy -> gy+d at gx+w)
  final rightPath = Path()
    ..moveTo(b2.dx, b2.dy)
    ..lineTo(b1.dx, b1.dy)
    ..lineTo(t1.dx, t1.dy)
    ..lineTo(t2.dx, t2.dy)
    ..close();
  canvas.drawPath(rightPath, Paint()..color = rightC);

  // Top face
  final topPath = Path()
    ..moveTo(t0.dx, t0.dy)
    ..lineTo(t1.dx, t1.dy)
    ..lineTo(t2.dx, t2.dy)
    ..lineTo(t3.dx, t3.dy)
    ..close();
  canvas.drawPath(topPath, Paint()..color = topC);

  // Soft highlight on top edge
  canvas.drawLine(
    t0,
    t1,
    Paint()
      ..color = AppColors.surface.withValues(alpha: 0.35)
      ..strokeWidth = 1.5 * proj.scale,
  );
  // Prevent unused warning on b0
  if (b0.dx.isNaN) return;
}

void drawIsoFurniture(
  Canvas canvas,
  IsoProjection proj,
  FurnitureItem f, {
  bool musicPlaying = false,
  double pulse = 0,
  bool isGhost = false,
  bool ghostBlocked = false,
}) {
  final spec = FurnitureSpec.of(f.type);
  final w = (f.rotation % 180 == 0 ? spec.w : spec.d).toDouble();
  final d = (f.rotation % 180 == 0 ? spec.d : spec.w).toDouble();
  final gx = f.x.toDouble();
  final gy = f.y.toDouble();

  if (isGhost) {
    final p0 = proj.toScreen(gx, gy);
    final p1 = proj.toScreen(gx + w, gy);
    final p2 = proj.toScreen(gx + w, gy + d);
    final p3 = proj.toScreen(gx, gy + d);
    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = (ghostBlocked ? AppColors.error : AppColors.lavenderDark)
            .withValues(alpha: 0.38),
    );
    return;
  }

  // Contact shadow
  if (!spec.isFlat) {
    final center = proj.toScreen(gx + w * 0.5, gy + d * 0.5);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: 48 * w * proj.scale,
        height: 24 * d * proj.scale,
      ),
      Paint()..color = AppColors.ink.withValues(alpha: 0.14),
    );
  }

  switch (f.type) {
    case FurnitureType.rug:
      final p0 = proj.toScreen(gx + 0.08, gy + 0.08);
      final p1 = proj.toScreen(gx + w - 0.08, gy + 0.08);
      final p2 = proj.toScreen(gx + w - 0.08, gy + d - 0.08);
      final p3 = proj.toScreen(gx + 0.08, gy + d - 0.08);
      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = AppColors.lavender.withValues(alpha: 0.55),
      );
    case FurnitureType.sofa:
      drawIsoPrism(canvas, proj, gx + 0.08, gy + 0.1, w - 0.16, d - 0.2, 22,
          AppColors.lavenderDark);
      drawIsoPrism(canvas, proj, gx + 0.1, gy + 0.1, w - 0.2, 0.25, 40,
          AppColors.lavender);
    case FurnitureType.armchair:
    case FurnitureType.chair:
      drawIsoPrism(canvas, proj, gx + 0.15, gy + 0.15, 0.7, 0.7, 20,
          AppColors.tanDark);
      drawIsoPrism(canvas, proj, gx + 0.15, gy + 0.15, 0.7, 0.22, 38,
          AppColors.lavenderDark);
    case FurnitureType.beanBag:
      final c = proj.toScreen(gx + 0.5, gy + 0.5, z: 12);
      canvas.drawOval(
        Rect.fromCenter(
          center: c,
          width: 46 * proj.scale,
          height: 32 * proj.scale,
        ),
        Paint()..color = AppColors.lavenderDark,
      );
    case FurnitureType.logBench:
      drawIsoPrism(canvas, proj, gx + 0.1, gy + 0.2, w - 0.2, 0.55, 18,
          AppColors.tanDark);
    case FurnitureType.table:
    case FurnitureType.popcornTable:
      drawIsoPrism(canvas, proj, gx + 0.38, gy + 0.38, 0.24, 0.24, 22,
          AppColors.tanDark);
      drawIsoPrism(canvas, proj, gx + 0.12, gy + 0.12, 0.76, 0.76, 8,
          AppColors.tan, zBase: 22);
      if (f.type == FurnitureType.popcornTable) {
        final top = proj.toScreen(gx + 0.5, gy + 0.5, z: 36);
        canvas.drawCircle(
          top,
          10 * proj.scale,
          Paint()..color = AppColors.cream,
        );
      }
    case FurnitureType.desk:
      drawIsoPrism(canvas, proj, gx + 0.1, gy + 0.12, w - 0.2, d - 0.24, 28,
          AppColors.tanDark);
      drawIsoPrism(canvas, proj, gx + 0.08, gy + 0.1, w - 0.16, d - 0.2, 6,
          AppColors.creamDark, zBase: 28);
    case FurnitureType.bookshelf:
      drawIsoPrism(canvas, proj, gx + 0.12, gy + 0.12, 0.76, 0.65, 68,
          AppColors.tanDark);
      drawIsoPrism(canvas, proj, gx + 0.18, gy + 0.2, 0.64, 0.45, 12,
          AppColors.lavender, zBase: 42);
    case FurnitureType.bed:
      drawIsoPrism(canvas, proj, gx + 0.08, gy + 0.08, w - 0.16, d - 0.16, 18,
          AppColors.tanDark);
      drawIsoPrism(canvas, proj, gx + 0.12, gy + 0.12, w - 0.24, d - 0.24, 10,
          AppColors.lavenderLight, zBase: 18);
      drawIsoPrism(canvas, proj, gx + 0.2, gy + 0.2, 0.65, 0.45, 8,
          AppColors.surface, zBase: 28);
    case FurnitureType.tv:
      drawIsoPrism(canvas, proj, gx + 0.1, gy + 0.2, w - 0.2, 0.5, 18,
          AppColors.ink);
      drawIsoPrism(canvas, proj, gx + 0.2, gy + 0.3, w - 0.4, 0.15, 42,
          AppColors.lavenderDark, zBase: 18);
    case FurnitureType.speaker:
      final scalePulse = musicPlaying ? (1 + math.sin(pulse * math.pi * 2) * 4) : 0.0;
      drawIsoPrism(canvas, proj, gx + 0.2, gy + 0.2, 0.6, 0.6, 46 + scalePulse,
          AppColors.ink);
      final sc = proj.toScreen(gx + 0.5, gy + 0.5, z: 32);
      canvas.drawCircle(
        sc,
        8 * proj.scale,
        Paint()..color = AppColors.lavender,
      );
    case FurnitureType.lamp:
      drawIsoPrism(canvas, proj, gx + 0.42, gy + 0.42, 0.16, 0.16, 48,
          AppColors.tanDark);
      final top = proj.toScreen(gx + 0.5, gy + 0.5, z: 54);
      canvas.drawCircle(
        top,
        14 * proj.scale,
        Paint()..color = AppColors.cream,
      );
    case FurnitureType.plant:
      drawIsoPrism(canvas, proj, gx + 0.28, gy + 0.28, 0.44, 0.44, 18,
          AppColors.tanDark);
      final leafC = proj.toScreen(gx + 0.5, gy + 0.5, z: 32);
      canvas.drawCircle(
        leafC,
        16 * proj.scale,
        Paint()..color = AppColors.online,
      );
      canvas.drawCircle(
        leafC + Offset(-6 * proj.scale, -5 * proj.scale),
        10 * proj.scale,
        Paint()..color = Color.lerp(AppColors.online, AppColors.cream, 0.28)!,
      );
    case FurnitureType.guitarStand:
      drawIsoPrism(canvas, proj, gx + 0.35, gy + 0.35, 0.3, 0.3, 44,
          AppColors.tan);
    case FurnitureType.poster:
      drawIsoPrism(canvas, proj, gx + 0.15, gy + 0.15, 0.7, 0.1, 34,
          AppColors.lavender);
  }
}

/// Dynamic layer painter (depth-sorted furniture + chibi avatars + overlays).
class RoomIsoDynamicPainter extends CustomPainter {
  RoomIsoDynamicPainter({
    required this.room,
    required this.proj,
    required this.controller,
    this.ghostFurniture,
    this.ghostBlocked = false,
  }) : super(repaint: controller);

  final RoomEntity room;
  final IsoProjection proj;
  final RoomEngineController controller;
  final FurnitureItem? ghostFurniture;
  final bool ghostBlocked;

  @override
  void paint(Canvas canvas, Size size) {
    // Nearby voice circle on floor
    if (controller.nearbyVoice && controller.states.containsKey('me')) {
      final me = controller.states['me']!;
      final center = proj.toScreen(me.renderX + 0.5, me.renderY + 0.5);
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: IsoProjection.tileW * 4.0 * proj.scale,
          height: IsoProjection.tileH * 4.0 * proj.scale,
        ),
        Paint()..color = AppColors.lavender.withValues(alpha: 0.18),
      );
    }

    // Type-specific live ambient animations
    _drawRoomTypeAmbience(canvas, size);

    // Flat rugs first
    for (final f in room.furniture.where((e) => FurnitureSpec.of(e.type).isFlat)) {
      drawIsoFurniture(canvas, proj, f);
    }

    // Depth-sorted non-flat furniture + avatars
    final entries = <({double depth, VoidCallback draw})>[];

    for (final f
        in room.furniture.where((e) => !FurnitureSpec.of(e.type).isFlat)) {
      final d = proj.depthOf(f.x + 0.5, f.y + 0.5);
      entries.add((
        depth: d,
        draw: () => drawIsoFurniture(
          canvas,
          proj,
          f,
          musicPlaying: controller.musicPlaying || room.nowPlayingTitle != null,
          pulse: controller.soundPhase,
        ),
      ));
    }

    if (ghostFurniture != null) {
      entries.add((
        depth: proj.depthOf(
          ghostFurniture!.x + 0.5,
          ghostFurniture!.y + 0.5,
          z: 5,
        ),
        draw: () => drawIsoFurniture(
          canvas,
          proj,
          ghostFurniture!,
          isGhost: true,
          ghostBlocked: ghostBlocked,
        ),
      ));
    }

    for (final s in controller.states.values) {
      final d = proj.depthOf(s.renderX + 0.5, s.renderY + 0.5, z: 10);
      entries.add((
        depth: d,
        draw: () => _drawResident(canvas, s),
      ));
    }

    entries.sort((a, b) => a.depth.compareTo(b.depth));
    for (final e in entries) {
      e.draw();
    }

    // Floating heart flight
    if (controller.heartProgress > 0 &&
        controller.heartFromId != null &&
        controller.heartToId != null) {
      final from = controller.states[controller.heartFromId];
      final to = controller.states[controller.heartToId];
      if (from != null && to != null) {
        final p1 = proj.toScreen(from.renderX + 0.5, from.renderY + 0.5, z: 60);
        final p2 = proj.toScreen(to.renderX + 0.5, to.renderY + 0.5, z: 70);
        final pos = Offset.lerp(p1, p2, controller.heartProgress)! -
            Offset(0, math.sin(controller.heartProgress * math.pi) * 40);
        final tp = TextPainter(
          text: const TextSpan(text: '❤️', style: TextStyle(fontSize: 22)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // Lighting overlay
    if (room.lighting == RoomLighting.evening) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = AppColors.tan.withValues(alpha: 0.15),
      );
    } else if (room.lighting == RoomLighting.night) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = AppColors.ink.withValues(alpha: 0.45),
      );
      for (final f in room.furniture.where(
          (e) => e.type == FurnitureType.lamp || e.type == FurnitureType.tv)) {
        final c = proj.toScreen(f.x + 0.5, f.y + 0.5, z: 42);
        canvas.drawCircle(
          c,
          75 * proj.scale,
          Paint()
            ..shader = ui.Gradient.radial(
              c,
              75 * proj.scale,
              [
                AppColors.cream.withValues(alpha: 0.35),
                AppColors.cream.withValues(alpha: 0.0),
              ],
            ),
        );
      }
    }
  }

  void _drawRoomTypeAmbience(Canvas canvas, Size size) {
    final s = proj.scale;
    final phase = controller.soundPhase;
    switch (room.type) {
      case RoomType.music:
        // Sweeping stage spotlight cones + disco sparkles
        final sweep = math.sin(phase * math.pi * 2) * 1.4;
        final top = proj.toScreen(5.0, 1.0, z: 120);
        final beamEnd = proj.toScreen(5.0 + sweep, 6.0);
        final cone = Path()
          ..moveTo(top.dx, top.dy)
          ..lineTo(beamEnd.dx - 45 * s, beamEnd.dy)
          ..lineTo(beamEnd.dx + 45 * s, beamEnd.dy)
          ..close();
        canvas.drawPath(
          cone,
          Paint()..color = AppColors.lavender.withValues(alpha: 0.18),
        );
        // Disco ball sparkles
        for (int i = 0; i < 6; i++) {
          final sp = proj.toScreen(
            2.0 + (i * 1.3 + phase * 3) % 7,
            2.0 + (i * 1.7) % 6,
          );
          canvas.drawCircle(
            sp,
            (2.2 + math.sin(phase * math.pi * 2 + i) * 1.2) * s,
            Paint()..color = AppColors.cream.withValues(alpha: 0.7),
          );
        }
      case RoomType.movie:
        // Big screen glow cast on the cinema floor
        final c = proj.toScreen(5.0, 3.5);
        canvas.drawOval(
          Rect.fromCenter(
            center: c,
            width: 190 * s,
            height: 95 * s,
          ),
          Paint()
            ..color = AppColors.lavenderLight
                .withValues(alpha: 0.16 + math.sin(phase * math.pi * 2) * 0.04),
        );
      case RoomType.gaming:
        // Pulsing neon floor strips
        final alpha = 0.25 + math.sin(phase * math.pi * 2).abs() * 0.45;
        final a = proj.toScreen(1.0, 1.0);
        final b = proj.toScreen(9.0, 1.0);
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = AppColors.lavender.withValues(alpha: alpha)
            ..strokeWidth = 3 * s,
        );
      case RoomType.study:
        _drawWallClock(canvas, proj, phase);
      case RoomType.personal:
      case RoomType.hangout:
        break;
    }
  }

  void _drawResident(Canvas canvas, AnimatedResidentState s) {
    final foot = proj.toScreen(s.renderX + 0.5, s.renderY + 0.5);
    final totalH = 82.0 * proj.scale;

    AvatarPainter.drawChibi(
      canvas,
      foot,
      totalH,
      s.resident.avatar,
      breath: controller.breath,
      walkPhase: s.walkPhase,
      isWalking: s.path.isNotEmpty,
      sitting: s.resident.sittingOnId != null,
      talking: s.resident.isSpeaking,
      talkPhase: controller.soundPhase,
      wave: s.wave,
      blink: controller.isBlinking,
      facingRight: s.facingRight,
    );

    // Name pill under avatar (ink 70%, cream 12sp, radius 12)
    final np = TextPainter(
      text: TextSpan(
        text: s.resident.name,
        style: TextStyle(
          color: AppColors.cream,
          fontSize: (12 * proj.scale).clamp(9.0, 14.0),
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final pillRect = Rect.fromCenter(
      center: foot + Offset(0, 14 * proj.scale),
      width: np.width + 14 * proj.scale,
      height: 20 * proj.scale,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, const Radius.circular(12)),
      Paint()..color = AppColors.ink.withValues(alpha: 0.70),
    );
    np.paint(
      canvas,
      pillRect.center - Offset(np.width / 2, np.height / 2),
    );

    // Speaking bubble (surface rounded bubble + tail + lavenderDark mic + 2 sound arcs)
    final headTop = foot - Offset(0, totalH * 1.04);
    if (s.resident.isSpeaking) {
      final bw = 46 * proj.scale;
      final bh = 24 * proj.scale;
      final bRect = Rect.fromCenter(
        center: headTop - Offset(0, 14 * proj.scale),
        width: bw,
        height: bh,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bRect, const Radius.circular(12)),
        Paint()..color = AppColors.surface,
      );
      // Mic dot + sound arcs
      final micC = bRect.center - Offset(7 * proj.scale, 0);
      canvas.drawCircle(
        micC,
        3.5 * proj.scale,
        Paint()..color = AppColors.lavenderDark,
      );
      final arcP = Paint()
        ..color = AppColors.lavenderDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * proj.scale
        ..strokeCap = StrokeCap.round;
      final a1 = 0.5 + math.sin(controller.soundPhase * math.pi * 2) * 0.5;
      canvas.drawArc(
        Rect.fromCircle(center: micC, radius: 7 * proj.scale),
        -0.7,
        1.4,
        false,
        arcP..color = AppColors.lavenderDark.withValues(alpha: 0.4 + 0.6 * a1),
      );
      canvas.drawArc(
        Rect.fromCircle(center: micC, radius: 11 * proj.scale),
        -0.7,
        1.4,
        false,
        arcP..color = AppColors.lavenderDark.withValues(alpha: 0.9 - 0.5 * a1),
      );
    }

    // Floating emote bubble for 2s
    final emote = s.resident.emote;
    final emoteAt = s.resident.emoteAt;
    if (emote != null &&
        emoteAt != null &&
        DateTime.now().difference(emoteAt).inMilliseconds < 2200) {
      final ep = TextPainter(
        text: TextSpan(
          text: emote,
          style: TextStyle(fontSize: 20 * proj.scale),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      ep.paint(
        canvas,
        headTop - Offset(ep.width / 2, 38 * proj.scale),
      );
    }
  }

  @override
  bool shouldRepaint(RoomIsoDynamicPainter old) =>
      old.room != room ||
      old.proj.rotationQuarterTurns != proj.rotationQuarterTurns ||
      old.ghostFurniture != ghostFurniture ||
      old.ghostBlocked != ghostBlocked;
}

/// Interactive isometric room canvas with cached static Picture, pinch-zoom (0.8-1.6),
/// tap-to-walk / sit / hit-test avatars, and optional 90-degree rotation.
class RoomIsoCanvas extends StatefulWidget {
  const RoomIsoCanvas({
    super.key,
    required this.room,
    required this.controller,
    required this.editMode,
    this.rotationQuarterTurns = 0,
    this.selectedFurnitureId,
    this.onTapFloor,
    this.onTapFurniture,
    this.onTapResident,
    this.onLongPressMe,
    this.onMoveFurniture,
  });

  final RoomEntity room;
  final RoomEngineController controller;
  final bool editMode;
  final int rotationQuarterTurns;
  final String? selectedFurnitureId;
  final void Function(int gx, int gy)? onTapFloor;
  final void Function(FurnitureItem item)? onTapFurniture;
  final void Function(RoomResident resident)? onTapResident;
  final VoidCallback? onLongPressMe;
  final void Function(String id, int gx, int gy)? onMoveFurniture;

  @override
  State<RoomIsoCanvas> createState() => _RoomIsoCanvasState();
}

class _RoomIsoCanvasState extends State<RoomIsoCanvas> {
  final _transformCtrl = TransformationController();
  ui.Picture? _cachedStatic;
  int _staticKey = 0;

  @override
  void dispose() {
    _cachedStatic?.dispose();
    _transformCtrl.dispose();
    super.dispose();
  }

  ui.Picture _getStaticPicture(Size size, IsoProjection proj) {
    final key = Object.hash(
      size.width.round(),
      size.height.round(),
      widget.room.themeIndex,
      widget.room.wallDecor,
      widget.room.gridRows,
      widget.room.gridCols,
      widget.editMode,
      widget.rotationQuarterTurns,
    );
    if (_cachedStatic != null && _staticKey == key) {
      return _cachedStatic!;
    }
    _cachedStatic?.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size);
    paintIsoRoomStatic(
      canvas,
      size,
      widget.room,
      proj,
      editMode: widget.editMode,
    );
    _cachedStatic = recorder.endRecording();
    _staticKey = key;
    return _cachedStatic!;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final proj = IsoProjection.fit(
          size: size,
          rows: widget.room.gridRows,
          cols: widget.room.gridCols,
          rotationQuarterTurns: widget.rotationQuarterTurns,
        );
        final staticPic = _getStaticPicture(size, proj);

        return InteractiveViewer(
          transformationController: _transformCtrl,
          minScale: 0.8,
          maxScale: 1.6,
          boundaryMargin: const EdgeInsets.all(60),
          child: GestureDetector(
            onTapUp: (details) {
              // Hit-test residents first
              for (final s in widget.controller.states.values) {
                final foot = proj.toScreen(s.renderX + 0.5, s.renderY + 0.5);
                final headCenter = foot - Offset(0, 46 * proj.scale);
                if ((details.localPosition - headCenter).distance <
                    34 * proj.scale) {
                  widget.onTapResident?.call(s.resident);
                  return;
                }
              }

              final (rawX, rawY) = proj.toGrid(details.localPosition);
              final gx = rawX.floor().clamp(0, widget.room.gridCols - 1);
              final gy = rawY.floor().clamp(0, widget.room.gridRows - 1);

              if (widget.editMode) {
                final hit = _furnitureAt(gx, gy);
                if (hit != null) {
                  widget.onTapFurniture?.call(hit);
                } else if (widget.selectedFurnitureId != null) {
                  widget.onMoveFurniture
                      ?.call(widget.selectedFurnitureId!, gx, gy);
                }
                return;
              }

              final hitF = _furnitureAt(gx, gy);
              if (hitF != null) {
                widget.onTapFurniture?.call(hitF);
              } else {
                widget.onTapFloor?.call(gx, gy);
              }
            },
            onLongPressStart: (details) {
              final me = widget.controller.states['me'];
              if (me == null) return;
              final foot = proj.toScreen(me.renderX + 0.5, me.renderY + 0.5);
              if ((details.localPosition - foot).distance < 60 * proj.scale) {
                widget.onLongPressMe?.call();
              }
            },
            child: Stack(
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    size: size,
                    painter: _StaticPicturePainter(staticPic),
                  ),
                ),
                RepaintBoundary(
                  child: CustomPaint(
                    size: size,
                    painter: RoomIsoDynamicPainter(
                      room: widget.room,
                      proj: proj,
                      controller: widget.controller,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  FurnitureItem? _furnitureAt(int gx, int gy) {
    for (final f in widget.room.furniture) {
      final spec = FurnitureSpec.of(f.type);
      final w = f.rotation % 180 == 0 ? spec.w : spec.d;
      final d = f.rotation % 180 == 0 ? spec.d : spec.w;
      if (gx >= f.x && gx < f.x + w && gy >= f.y && gy < f.y + d) {
        return f;
      }
    }
    return null;
  }
}

class _StaticPicturePainter extends CustomPainter {
  const _StaticPicturePainter(this.picture);
  final ui.Picture picture;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPicture(picture);

  @override
  bool shouldRepaint(_StaticPicturePainter old) => old.picture != picture;
}

/// Checks whether placing [item] at (gx, gy) overlaps another non-flat item.
bool isFurnitureBlocked(
  RoomEntity room,
  FurnitureItem item,
  int gx,
  int gy,
) {
  final spec = FurnitureSpec.of(item.type);
  final w = item.rotation % 180 == 0 ? spec.w : spec.d;
  final d = item.rotation % 180 == 0 ? spec.d : spec.w;
  if (gx < 0 || gy < 0 || gx + w > room.gridCols || gy + d > room.gridRows) {
    return true;
  }
  final occupied = BfsPathfinder.occupiedTiles(
    room.furniture,
    ignoreFurnitureId: item.id,
  );
  for (int dx = 0; dx < w; dx++) {
    for (int dy = 0; dy < d; dy++) {
      if (occupied.contains(GridPoint(gx + dx, gy + dy))) return true;
    }
  }
  return false;
}
