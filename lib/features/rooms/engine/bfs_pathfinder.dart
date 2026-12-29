import 'dart:collection';

import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';

class GridPoint {
  const GridPoint(this.x, this.y);
  final int x;
  final int y;

  @override
  bool operator ==(Object other) =>
      other is GridPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class BfsPathfinder {
  BfsPathfinder._();

  static Set<GridPoint> occupiedTiles(
    List<FurnitureItem> furniture, {
    String? ignoreFurnitureId,
  }) {
    final blocked = <GridPoint>{};
    for (final f in furniture) {
      if (f.id == ignoreFurnitureId) continue;
      final spec = FurnitureSpec.of(f.type);
      if (spec.isFlat) continue;
      final w = f.rotation % 180 == 0 ? spec.w : spec.d;
      final d = f.rotation % 180 == 0 ? spec.d : spec.w;
      for (int dx = 0; dx < w; dx++) {
        for (int dy = 0; dy < d; dy++) {
          blocked.add(GridPoint(f.x + dx, f.y + dy));
        }
      }
    }
    return blocked;
  }

  static List<GridPoint> findPath({
    required int rows,
    required int cols,
    required GridPoint start,
    required GridPoint goal,
    required List<FurnitureItem> furniture,
  }) {
    final blocked = occupiedTiles(furniture)..remove(goal);

    final clampedGoal = GridPoint(
      goal.x.clamp(0, cols - 1),
      goal.y.clamp(0, rows - 1),
    );
    final clampedStart = GridPoint(
      start.x.clamp(0, cols - 1),
      start.y.clamp(0, rows - 1),
    );
    if (clampedStart == clampedGoal) return [clampedGoal];

    final queue = Queue<GridPoint>()..add(clampedStart);
    final cameFrom = <GridPoint, GridPoint?>{clampedStart: null};
    const dirs = [
      GridPoint(1, 0),
      GridPoint(-1, 0),
      GridPoint(0, 1),
      GridPoint(0, -1),
    ];

    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      if (cur == clampedGoal) break;
      for (final d in dirs) {
        final next = GridPoint(cur.x + d.x, cur.y + d.y);
        if (next.x < 0 || next.x >= cols || next.y < 0 || next.y >= rows) {
          continue;
        }
        if (blocked.contains(next) || cameFrom.containsKey(next)) continue;
        cameFrom[next] = cur;
        queue.add(next);
      }
    }

    if (!cameFrom.containsKey(clampedGoal)) {
      return [clampedGoal];
    }

    final path = <GridPoint>[];
    GridPoint? cur = clampedGoal;
    while (cur != null && cur != clampedStart) {
      path.add(cur);
      cur = cameFrom[cur];
    }
    return path.reversed.toList();
  }
}
