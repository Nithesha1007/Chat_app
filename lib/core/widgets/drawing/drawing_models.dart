import 'dart:ui';

import 'package:equatable/equatable.dart';

enum StrokeTool { pen, pencil, marker }

enum ShapeType { line, arrow, rect, ellipse }

enum DrawingTool {
  pen,
  pencil,
  marker,
  eraser,
  line,
  arrow,
  rect,
  ellipse,
}

sealed class DrawingItem extends Equatable {
  const DrawingItem({required this.id});

  final String id;

  Map<String, dynamic> toJson();

  factory DrawingItem.fromJson(Map<String, dynamic> json) {
    final kind = json['kind'] as String?;
    if (kind == 'shape') {
      return ShapeItem.fromJson(json);
    }
    return StrokeItem.fromJson(json);
  }
}

class StrokeItem extends DrawingItem {
  const StrokeItem({
    required super.id,
    required this.points,
    required this.color,
    required this.width,
    this.tool = StrokeTool.pen,
    this.opacity = 1.0,
  });

  final List<Offset> points;
  final int color;
  final double width;
  final StrokeTool tool;
  final double opacity;

  factory StrokeItem.fromJson(Map<String, dynamic> json) {
    final rawPts = (json['points'] as List?) ?? const [];
    final pts = <Offset>[
      for (final p in rawPts)
        if (p is List && p.length >= 2)
          Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()),
    ];
    return StrokeItem(
      id: (json['id'] as String?) ?? '',
      points: pts,
      color: (json['color'] as int?) ?? 0xFF3B2F4A,
      width: ((json['width'] as num?) ?? 3.0).toDouble(),
      tool: StrokeTool.values.firstWhere(
        (t) => t.name == json['tool'],
        orElse: () => StrokeTool.pen,
      ),
      opacity: ((json['opacity'] as num?) ?? 1.0).toDouble(),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'kind': 'stroke',
        'id': id,
        'points': [
          for (final p in points) [p.dx, p.dy],
        ],
        'color': color,
        'width': width,
        'tool': tool.name,
        'opacity': opacity,
      };

  @override
  List<Object?> get props => [id, points, color, width, tool, opacity];
}

class ShapeItem extends DrawingItem {
  const ShapeItem({
    required super.id,
    required this.type,
    required this.from,
    required this.to,
    required this.color,
    required this.width,
    this.filled = false,
  });

  final ShapeType type;
  final Offset from;
  final Offset to;
  final int color;
  final double width;
  final bool filled;

  factory ShapeItem.fromJson(Map<String, dynamic> json) {
    final f = (json['from'] as List?) ?? const [0, 0];
    final t = (json['to'] as List?) ?? const [0, 0];
    return ShapeItem(
      id: (json['id'] as String?) ?? '',
      type: ShapeType.values.firstWhere(
        (s) => s.name == json['type'],
        orElse: () => ShapeType.line,
      ),
      from: Offset((f[0] as num).toDouble(), (f[1] as num).toDouble()),
      to: Offset((t[0] as num).toDouble(), (t[1] as num).toDouble()),
      color: (json['color'] as int?) ?? 0xFF3B2F4A,
      width: ((json['width'] as num?) ?? 3.0).toDouble(),
      filled: (json['filled'] as bool?) ?? false,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'kind': 'shape',
        'id': id,
        'type': type.name,
        'from': [from.dx, from.dy],
        'to': [to.dx, to.dy],
        'color': color,
        'width': width,
        'filled': filled,
      };

  @override
  List<Object?> get props => [id, type, from, to, color, width, filled];
}
