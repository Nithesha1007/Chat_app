import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/canvas_colors.dart';

class PresenceFriend {
  const PresenceFriend({
    required this.id,
    required this.name,
    required this.color,
    required this.position,
    this.isDrawing = false,
  });

  final String id;
  final String name;
  final Color color;
  final Offset position;
  final bool isDrawing;

  PresenceFriend copyWith({Offset? position, bool? isDrawing}) =>
      PresenceFriend(
        id: id,
        name: name,
        color: color,
        position: position ?? this.position,
        isDrawing: isDrawing ?? this.isDrawing,
      );
}

/// Drives simulated live friends (cursors + periodic strokes/notes) for demos.
class PresenceSimulator {
  PresenceSimulator({
    List<(String id, String name)>? friends,
    this.onRemoteEdit,
  }) : _friendsSeed = friends ??
            const [
              ('c2', 'Priya'),
              ('c3', 'Arun Kumar'),
            ];

  final List<(String id, String name)> _friendsSeed;
  final void Function(PresenceFriend friend)? onRemoteEdit;

  final _controller = StreamController<List<PresenceFriend>>.broadcast();
  final _rng = math.Random();
  List<PresenceFriend> _current = [];
  Timer? _moveTimer;
  Timer? _editTimer;

  Stream<List<PresenceFriend>> get stream => _controller.stream;
  List<PresenceFriend> get current => _current;
  bool get isRunning => _moveTimer != null;

  void start() {
    if (isRunning) return;
    _current = [
      for (var i = 0; i < math.min(2, _friendsSeed.length); i++)
        PresenceFriend(
          id: _friendsSeed[i].$1,
          name: _friendsSeed[i].$2,
          color: CanvasColors.inkAt(i + 1),
          position: Offset(240.0 + i * 260, 220.0 + i * 140),
          isDrawing: i == 0,
        ),
    ];
    _controller.add(_current);

    _moveTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
      _current = [
        for (final f in _current)
          f.copyWith(
            position: Offset(
              (f.position.dx + (_rng.nextDouble() - 0.5) * 90).clamp(60, 2800),
              (f.position.dy + (_rng.nextDouble() - 0.5) * 90).clamp(60, 2800),
            ),
            isDrawing: _rng.nextBool(),
          ),
      ];
      if (!_controller.isClosed) _controller.add(_current);
    });

    _scheduleNextEdit();
  }

  void _scheduleNextEdit() {
    final secs = 10 + _rng.nextInt(11); // 10-20s
    _editTimer = Timer(Duration(seconds: secs), () {
      if (!isRunning || _current.isEmpty) return;
      final actor = _current[_rng.nextInt(_current.length)];
      onRemoteEdit?.call(actor);
      _scheduleNextEdit();
    });
  }

  void stop() {
    _moveTimer?.cancel();
    _editTimer?.cancel();
    _moveTimer = null;
    _editTimer = null;
    _current = [];
    if (!_controller.isClosed) _controller.add(_current);
  }

  void dispose() {
    stop();
    _controller.close();
  }
}
