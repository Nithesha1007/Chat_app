import 'dart:ui';

/// Isometric 2.5D projection (tileW=96, tileH=48) with 90-degree rotation.
class IsoProjection {
  const IsoProjection({
    required this.origin,
    this.scale = 1.0,
    this.rotationQuarterTurns = 0,
    this.rows = 10,
    this.cols = 10,
  });

  static const double tileW = 96.0;
  static const double tileH = 48.0;

  final Offset origin;
  final double scale;
  final int rotationQuarterTurns;
  final int rows;
  final int cols;

  (double rx, double ry) _rotate(double gx, double gy) {
    final maxX = cols - 1.0;
    final maxY = rows - 1.0;
    switch (rotationQuarterTurns % 4) {
      case 1:
        return (maxY - gy, gx);
      case 2:
        return (maxX - gx, maxY - gy);
      case 3:
        return (gy, maxX - gx);
      default:
        return (gx, gy);
    }
  }

  (double gx, double gy) _unrotate(double rx, double ry) {
    final maxX = cols - 1.0;
    final maxY = rows - 1.0;
    switch (rotationQuarterTurns % 4) {
      case 1:
        return (ry, maxY - rx);
      case 2:
        return (maxX - rx, maxY - ry);
      case 3:
        return (maxX - ry, rx);
      default:
        return (rx, ry);
    }
  }

  Offset toScreen(double gx, double gy, {double z = 0}) {
    final (rx, ry) = _rotate(gx, gy);
    final sx = origin.dx + (rx - ry) * (tileW * 0.5) * scale;
    final sy = origin.dy + (rx + ry) * (tileH * 0.5) * scale - z * scale;
    return Offset(sx, sy);
  }

  /// Inverse projection from screen coordinates back to grid coordinates (z=0).
  (double gx, double gy) toGrid(Offset screen) {
    final dx = (screen.dx - origin.dx) / (tileW * 0.5 * scale);
    final dy = (screen.dy - origin.dy) / (tileH * 0.5 * scale);
    final rx = (dx + dy) * 0.5;
    final ry = (dy - dx) * 0.5;
    return _unrotate(rx, ry);
  }

  double depthOf(double gx, double gy, {double z = 0}) {
    final (rx, ry) = _rotate(gx, gy);
    return (rx + ry) * 1000 + z;
  }

  /// Auto-fit origin & scale for a viewport size.
  factory IsoProjection.fit({
    required Size size,
    int rows = 10,
    int cols = 10,
    int rotationQuarterTurns = 0,
    double paddingFactor = 0.86,
  }) {
    final totalW = (cols + rows) * (tileW * 0.5);
    final totalH = (cols + rows) * (tileH * 0.5) + 160; // room for walls + sky
    final sx = (size.width * paddingFactor) / totalW;
    final sy = (size.height * paddingFactor) / totalH;
    final scale = sx < sy ? sx : sy;
    final origin = Offset(
      size.width * 0.5,
      size.height * 0.5 - (rows * tileH * 0.5 * scale) + 46 * scale,
    );
    return IsoProjection(
      origin: origin,
      scale: scale,
      rotationQuarterTurns: rotationQuarterTurns,
      rows: rows,
      cols: cols,
    );
  }
}
