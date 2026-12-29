import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/canvas_colors.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_models.dart';

class DrawingController extends ChangeNotifier {
  DrawingController({
    List<DrawingItem> initialItems = const [],
    DrawingTool initialTool = DrawingTool.pen,
    Color? initialColor,
    double initialWidth = 4.0,
  })  : _items = List.of(initialItems),
        _tool = initialTool,
        _color = (initialColor ?? CanvasColors.inkColors.first).toARGB32(),
        _width = initialWidth;

  List<DrawingItem> _items;
  final List<List<DrawingItem>> _undo = [];
  final List<List<DrawingItem>> _redo = [];

  DrawingTool _tool;
  int _color;
  double _width;
  bool _fillShapes = false;

  DrawingItem? _liveItem;
  final List<Offset> _livePoints = [];
  Offset? _shapeStart;

  List<DrawingItem> get items => List.unmodifiable(_items);
  DrawingItem? get liveItem => _liveItem;

  DrawingTool get tool => _tool;
  Color get color => Color(_color);
  double get width => _width;
  bool get fillShapes => _fillShapes;

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  void setTool(DrawingTool tool) {
    if (_tool == tool) return;
    _tool = tool;
    notifyListeners();
  }

  void setColor(Color color) {
    _color = color.toARGB32();
    notifyListeners();
  }

  void setWidth(double width) {
    _width = width.clamp(1.5, 24.0);
    notifyListeners();
  }

  void setFillShapes(bool filled) {
    _fillShapes = filled;
    notifyListeners();
  }

  void _pushUndo() {
    _undo.add(List.of(_items));
    if (_undo.length > 50) _undo.removeAt(0);
    _redo.clear();
  }

  void addItem(DrawingItem item) {
    _pushUndo();
    _items = [..._items, item];
    notifyListeners();
  }

  void removeItem(String id) {
    if (!_items.any((e) => e.id == id)) return;
    _pushUndo();
    _items = _items.where((e) => e.id != id).toList();
    notifyListeners();
  }

  void replaceItems(List<DrawingItem> next, {bool recordUndo = true}) {
    if (recordUndo) _pushUndo();
    _items = List.of(next);
    notifyListeners();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(List.of(_items));
    _items = _undo.removeLast();
    notifyListeners();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(List.of(_items));
    _items = _redo.removeLast();
    notifyListeners();
  }

  void clear() {
    if (_items.isEmpty) return;
    _pushUndo();
    _items = [];
    notifyListeners();
  }

  // ---------------- live gesture handling ----------------

  void startPointer(Offset point) {
    if (_tool == DrawingTool.eraser) {
      _eraseAt(point);
      return;
    }

    final shapeType = _shapeTypeFor(_tool);
    if (shapeType != null) {
      _shapeStart = point;
      _liveItem = ShapeItem(
        id: _newId(),
        type: shapeType,
        from: point,
        to: point,
        color: _color,
        width: _width,
        filled: _fillShapes,
      );
      notifyListeners();
      return;
    }

    _livePoints
      ..clear()
      ..add(point);
    _liveItem = _buildStroke(_livePoints);
    notifyListeners();
  }

  void movePointer(Offset point) {
    if (_tool == DrawingTool.eraser) {
      _eraseAt(point);
      return;
    }

    final shapeType = _shapeTypeFor(_tool);
    if (shapeType != null && _shapeStart != null) {
      _liveItem = ShapeItem(
        id: _liveItem?.id ?? _newId(),
        type: shapeType,
        from: _shapeStart!,
        to: point,
        color: _color,
        width: _width,
        filled: _fillShapes,
      );
      notifyListeners();
      return;
    }

    if (_livePoints.isNotEmpty) {
      if ((_livePoints.last - point).distance < 1.5) return;
      _livePoints.add(point);
      _liveItem = _buildStroke(_livePoints);
      notifyListeners();
    }
  }

  DrawingItem? endPointer() {
    final item = _liveItem;
    _liveItem = null;
    _livePoints.clear();
    _shapeStart = null;
    if (item != null) {
      addItem(item);
      return item;
    }
    notifyListeners();
    return null;
  }

  void cancelPointer() {
    if (_liveItem == null && _livePoints.isEmpty && _shapeStart == null) return;
    _liveItem = null;
    _livePoints.clear();
    _shapeStart = null;
    notifyListeners();
  }

  StrokeItem _buildStroke(List<Offset> pts) {
    final (strokeTool, width, opacity) = switch (_tool) {
      DrawingTool.pencil => (StrokeTool.pencil, _width * 0.65, 0.65),
      DrawingTool.marker => (StrokeTool.marker, _width * 2.4, 0.50),
      _ => (StrokeTool.pen, _width, 1.0),
    };
    return StrokeItem(
      id: _liveItem?.id ?? _newId(),
      points: List.of(pts),
      color: _color,
      width: width,
      tool: strokeTool,
      opacity: opacity,
    );
  }

  ShapeType? _shapeTypeFor(DrawingTool t) => switch (t) {
        DrawingTool.line => ShapeType.line,
        DrawingTool.arrow => ShapeType.arrow,
        DrawingTool.rect => ShapeType.rect,
        DrawingTool.ellipse => ShapeType.ellipse,
        _ => null,
      };

  void _eraseAt(Offset p) {
    final threshold = math.max(14.0, _width * 1.5);
    final hitIds = <String>[];
    for (final item in _items) {
      if (item is StrokeItem) {
        if (_hitsStroke(p, item.points, threshold + item.width / 2)) {
          hitIds.add(item.id);
        }
      } else if (item is ShapeItem) {
        if (_hitsShape(p, item, threshold + item.width / 2)) {
          hitIds.add(item.id);
        }
      }
    }
    if (hitIds.isEmpty) return;
    _pushUndo();
    _items = _items.where((e) => !hitIds.contains(e.id)).toList();
    notifyListeners();
  }

  bool _hitsStroke(Offset p, List<Offset> pts, double threshold) {
    if (pts.isEmpty) return false;
    if (pts.length == 1) return (pts.first - p).distance <= threshold;
    for (var i = 0; i < pts.length - 1; i++) {
      if (_distToSegment(p, pts[i], pts[i + 1]) <= threshold) return true;
    }
    return false;
  }

  bool _hitsShape(Offset p, ShapeItem s, double threshold) {
    final rect = Rect.fromPoints(s.from, s.to).inflate(threshold);
    if (!rect.contains(p)) return false;
    if (s.type == ShapeType.line || s.type == ShapeType.arrow) {
      return _distToSegment(p, s.from, s.to) <= threshold;
    }
    return true;
  }

  double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq == 0) return (p - a).distance;
    final t = ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq;
    final clamped = t.clamp(0.0, 1.0);
    final proj = Offset(a.dx + clamped * ab.dx, a.dy + clamped * ab.dy);
    return (p - proj).distance;
  }

  String _newId() => 'd_${DateTime.now().microsecondsSinceEpoch}';
}
