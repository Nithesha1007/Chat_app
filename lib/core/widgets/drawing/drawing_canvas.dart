import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_controller.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_models.dart';

class DrawingCanvas extends StatefulWidget {
  const DrawingCanvas({
    super.key,
    required this.controller,
    this.enabled = true,
    this.backgroundColor = Colors.transparent,
    this.onItemCommitted,
  });

  final DrawingController controller;
  final bool enabled;
  final Color backgroundColor;
  final ValueChanged<DrawingItem>? onItemCommitted;

  @override
  State<DrawingCanvas> createState() => DrawingCanvasState();
}

class DrawingCanvasState extends State<DrawingCanvas> {
  final GlobalKey _boundaryKey = GlobalKey();
  final Set<int> _activePointers = {};

  ui.Picture? _cachedPicture;
  List<DrawingItem>? _cachedItems;
  Size? _cachedSize;

  Future<Uint8List?> exportImage({double pixelRatio = 2.0}) async {
    final boundary = _boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  @override
  void dispose() {
    _cachedPicture?.dispose();
    super.dispose();
  }

  ui.Picture _pictureFor(List<DrawingItem> items, Size size) {
    if (_cachedPicture != null &&
        identical(_cachedItems, items) &&
        _cachedSize == size) {
      return _cachedPicture!;
    }
    _cachedPicture?.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size);
    for (final item in items) {
      _paintItem(canvas, item);
    }
    _cachedPicture = recorder.endRecording();
    _cachedItems = items;
    _cachedSize = size;
    return _cachedPicture!;
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: _boundaryKey,
      child: Container(
        color: widget.backgroundColor,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            _activePointers.add(e.pointer);
            if (!widget.enabled) return;
            if (_activePointers.length == 1) {
              widget.controller.startPointer(e.localPosition);
            } else {
              widget.controller.cancelPointer();
            }
          },
          onPointerMove: (e) {
            if (!widget.enabled) return;
            if (_activePointers.length == 1) {
              widget.controller.movePointer(e.localPosition);
            }
          },
          onPointerUp: (e) {
            _activePointers.remove(e.pointer);
            if (!widget.enabled) return;
            if (_activePointers.isEmpty) {
              final committed = widget.controller.endPointer();
              if (committed != null) widget.onItemCommitted?.call(committed);
            }
          },
          onPointerCancel: (e) {
            _activePointers.remove(e.pointer);
            widget.controller.cancelPointer();
          },
          child: AnimatedBuilder(
            animation: widget.controller,
            builder: (context, _) {
              return CustomPaint(
                size: Size.infinite,
                painter: _DrawingPainter(
                  items: widget.controller.items,
                  liveItem: widget.controller.liveItem,
                  pictureBuilder: _pictureFor,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DrawingPainter extends CustomPainter {
  _DrawingPainter({
    required this.items,
    required this.liveItem,
    required this.pictureBuilder,
  });

  final List<DrawingItem> items;
  final DrawingItem? liveItem;
  final ui.Picture Function(List<DrawingItem> items, Size size) pictureBuilder;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPicture(pictureBuilder(items, size));
    if (liveItem != null) {
      _paintItem(canvas, liveItem!);
    }
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter old) =>
      !identical(old.items, items) || old.liveItem != liveItem;
}

void _paintItem(Canvas canvas, DrawingItem item) {
  if (item is StrokeItem) {
    _paintStroke(canvas, item);
  } else if (item is ShapeItem) {
    _paintShape(canvas, item);
  }
}

void _paintStroke(Canvas canvas, StrokeItem s) {
  if (s.points.isEmpty) return;
  final paint = Paint()
    ..color = Color(s.color).withValues(alpha: s.opacity)
    ..strokeWidth = s.width
    ..strokeCap = s.tool == StrokeTool.marker ? StrokeCap.square : StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  if (s.points.length == 1) {
    canvas.drawCircle(
      s.points.first,
      s.width / 2,
      paint..style = PaintingStyle.fill,
    );
    return;
  }

  final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
  for (var i = 1; i < s.points.length - 1; i++) {
    final p0 = s.points[i];
    final p1 = s.points[i + 1];
    final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
    path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
  }
  path.lineTo(s.points.last.dx, s.points.last.dy);
  canvas.drawPath(path, paint);
}

void _paintShape(Canvas canvas, ShapeItem s) {
  final paint = Paint()
    ..color = Color(s.color)
    ..strokeWidth = s.width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = s.filled && (s.type == ShapeType.rect || s.type == ShapeType.ellipse)
        ? PaintingStyle.fill
        : PaintingStyle.stroke;

  switch (s.type) {
    case ShapeType.line:
      canvas.drawLine(s.from, s.to, paint);
    case ShapeType.arrow:
      canvas.drawLine(s.from, s.to, paint);
      final angle = math.atan2(s.to.dy - s.from.dy, s.to.dx - s.from.dx);
      const headLen = 16.0;
      const spread = 0.45;
      final p1 = Offset(
        s.to.dx - headLen * math.cos(angle - spread),
        s.to.dy - headLen * math.sin(angle - spread),
      );
      final p2 = Offset(
        s.to.dx - headLen * math.cos(angle + spread),
        s.to.dy - headLen * math.sin(angle + spread),
      );
      canvas.drawLine(s.to, p1, paint);
      canvas.drawLine(s.to, p2, paint);
    case ShapeType.rect:
      canvas.drawRect(Rect.fromPoints(s.from, s.to), paint);
    case ShapeType.ellipse:
      canvas.drawOval(Rect.fromPoints(s.from, s.to), paint);
  }
}
