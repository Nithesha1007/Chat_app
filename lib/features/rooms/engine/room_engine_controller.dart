import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/engine/bfs_pathfinder.dart';

class AnimatedResidentState {
  AnimatedResidentState({
    required this.resident,
    required this.renderX,
    required this.renderY,
  });

  RoomResident resident;
  double renderX;
  double renderY;
  final List<GridPoint> path = [];
  double tileProgress = 0;
  double walkPhase = 0;
  double wave = 0;
  bool facingRight = true;
}

/// 60fps Ticker-driven controller for isometric room residents, blinking,
/// 350ms/tile eased walking, sound arcs, and heart flight.
class RoomEngineController extends ChangeNotifier {
  final Map<String, AnimatedResidentState> _states = {};
  Ticker? _ticker;
  Duration _lastElapsed = Duration.zero;
  double breath = 0;
  double soundPhase = 0;
  double _blinkClock = 0;
  bool isBlinking = false;
  bool nearbyVoice = false;
  bool musicPlaying = false;

  // Floating heart flight state
  String? heartFromId;
  String? heartToId;
  double heartProgress = 0;

  Map<String, AnimatedResidentState> get states => _states;

  void attachTicker(TickerProvider vsync) {
    _ticker ??= vsync.createTicker(_onTick)..start();
  }

  void triggerHeart(String fromId, String toId) {
    heartFromId = fromId;
    heartToId = toId;
    heartProgress = 0.001;
    notifyListeners();
  }

  void syncResidents(List<RoomResident> residents) {
    final ids = residents.map((r) => r.userId).toSet();
    _states.removeWhere((k, _) => !ids.contains(k));
    for (final r in residents) {
      final existing = _states[r.userId];
      if (existing == null) {
        _states[r.userId] = AnimatedResidentState(
          resident: r,
          renderX: r.x,
          renderY: r.y,
        )..wave = 1.0; // wave on arrival
      } else {
        existing.resident = r;
      }
    }
    notifyListeners();
  }

  void setMyPath(List<GridPoint> path) {
    final me = _states['me'];
    if (me == null) return;
    me.path
      ..clear()
      ..addAll(path);
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    breath = (breath + dt * 0.45) % 1.0;
    soundPhase = (soundPhase + dt * 1.6) % 1.0;

    // Blink every ~3.8s for 140ms
    _blinkClock = (_blinkClock + dt) % 3.8;
    isBlinking = _blinkClock > 3.66;

    if (heartProgress > 0) {
      heartProgress += dt * 0.9;
      if (heartProgress >= 1.0) {
        heartProgress = 0;
        heartFromId = null;
        heartToId = null;
      }
    }

    for (final s in _states.values) {
      if (s.wave > 0) {
        s.wave = math.max(0, s.wave - dt * 0.85);
      }
      double targetX = s.resident.x;
      double targetY = s.resident.y;
      if (s.path.isNotEmpty) {
        targetX = s.path.first.x.toDouble();
        targetY = s.path.first.y.toDouble();
      }
      final dx = targetX - s.renderX;
      final dy = targetY - s.renderY;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist > 0.02) {
        if (dx.abs() > 0.01) s.facingRight = dx >= 0;
        // ~350ms per tile -> ~2.85 tiles/sec
        final step = math.min(dist, dt * 2.85);
        s.renderX += (dx / dist) * step;
        s.renderY += (dy / dist) * step;
        s.walkPhase = (s.walkPhase + dt * 11) % (math.pi * 2);
      } else {
        s.renderX = targetX;
        s.renderY = targetY;
        s.walkPhase = 0;
        if (s.path.isNotEmpty) {
          s.path.removeAt(0);
        }
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }
}
