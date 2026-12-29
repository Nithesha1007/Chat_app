import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

/// Pure Flutter ~1.2s animated reaction burst overlay (no external assets).
class ReactionBurstOverlay extends StatefulWidget {
  const ReactionBurstOverlay({
    super.key,
    required this.glyph,
    required this.onDone,
  });

  final String glyph;
  final VoidCallback onDone;

  @override
  State<ReactionBurstOverlay> createState() => _ReactionBurstOverlayState();
}

class _ReactionBurstOverlayState extends State<ReactionBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onDone();
        }
      });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;
          final fade = t < 0.15
              ? t / 0.15
              : (t > 0.78 ? (1.0 - t) / 0.22 : 1.0);
          return Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: _buildEffect(t),
          );
        },
      ),
    );
  }

  Widget _buildEffect(double t) {
    switch (widget.glyph) {
      case '❤️':
        return _HeartFloat(t: t);
      case '🔥':
        return _FireFlicker(t: t);
      case '😂':
        return _LaughBounce(t: t);
      case '👏':
        return _ClapSparks(t: t);
      case '🎉':
        return _PartyConfetti(t: t);
      default:
        return _GenericFloat(glyph: widget.glyph, t: t);
    }
  }
}

class _HeartFloat extends StatelessWidget {
  const _HeartFloat({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: List.generate(7, (i) {
        final delay = (i * 0.06).clamp(0.0, 0.4);
        final p = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
        final sway = math.sin(p * math.pi * 3 + i) * 28;
        return Align(
          alignment: Alignment(
            ((i - 3) * 0.22) + sway / 400,
            0.5 - p * 1.15,
          ),
          child: Transform.scale(
            scale: 0.8 + math.sin(p * math.pi) * 0.65,
            child: Text(
              '❤️',
              style: TextStyle(fontSize: 30 + (i % 3) * 8),
            ),
          ),
        );
      }),
    );
  }
}

class _FireFlicker extends StatelessWidget {
  const _FireFlicker({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: List.generate(6, (i) {
        final p = (t * 1.15 - i * 0.05).clamp(0.0, 1.0);
        final flicker = 1.0 + math.sin(t * math.pi * 12 + i) * 0.16;
        return Align(
          alignment: Alignment((i - 2.5) * 0.24, 0.55 - p * 0.9),
          child: Transform.scale(
            scale: flicker * (0.9 + (1 - p) * 0.4),
            child: const Text('🔥', style: TextStyle(fontSize: 38)),
          ),
        );
      }),
    );
  }
}

class _LaughBounce extends StatelessWidget {
  const _LaughBounce({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) {
    final bounce = (math.sin(t * math.pi * 4)).abs() * 28;
    final tilt = math.sin(t * math.pi * 6) * 0.2;
    return Center(
      child: Transform.translate(
        offset: Offset(0, -bounce),
        child: Transform.rotate(
          angle: tilt,
          child: Transform.scale(
            scale: 1.0 + math.sin(t * math.pi) * 0.6,
            child: const Text('😂', style: TextStyle(fontSize: 64)),
          ),
        ),
      ),
    );
  }
}

class _ClapSparks extends StatelessWidget {
  const _ClapSparks({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) {
    final shake = math.sin(t * math.pi * 10) * 8;
    return Stack(
      children: [
        Center(
          child: CustomPaint(
            size: const Size(220, 220),
            painter: _SparksPainter(t),
          ),
        ),
        Center(
          child: Transform.translate(
            offset: Offset(shake, 0),
            child: Transform.scale(
              scale: 1.0 + math.sin(t * math.pi) * 0.45,
              child: const Text('👏', style: TextStyle(fontSize: 62)),
            ),
          ),
        ),
      ],
    );
  }
}

class _SparksPainter extends CustomPainter {
  const _SparksPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const colors = [
      AppColors.lavender,
      AppColors.lavenderDark,
      AppColors.tan,
      AppColors.cream,
    ];
    for (int i = 0; i < 12; i++) {
      final angle = (i / 12) * math.pi * 2;
      final r1 = 34 + t * 55;
      final r2 = r1 + 16 * (1 - t);
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        center + Offset(math.cos(angle) * r1, math.sin(angle) * r1),
        center + Offset(math.cos(angle) * r2, math.sin(angle) * r2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparksPainter old) => old.t != t;
}

class _PartyConfetti extends StatelessWidget {
  const _PartyConfetti({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _ConfettiPainter(t)),
        ),
        Center(
          child: Transform.scale(
            scale: 0.9 + math.sin(t * math.pi) * 0.5,
            child: const Text('🎉', style: TextStyle(fontSize: 58)),
          ),
        ),
      ],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      AppColors.lavender,
      AppColors.lavenderDark,
      AppColors.tan,
      AppColors.cream,
    ];
    final rng = math.Random(42);
    for (int i = 0; i < 36; i++) {
      final startX = rng.nextDouble() * size.width;
      final speed = 0.6 + rng.nextDouble() * 0.7;
      final sway = math.sin(t * math.pi * 4 + i) * 24;
      final x = startX + sway;
      final y = -20 + (size.height + 60) * ((t * speed).clamp(0.0, 1.0));
      final paint = Paint()..color = colors[i % colors.length];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 6 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-5, -3, 10, 6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

class _GenericFloat extends StatelessWidget {
  const _GenericFloat({required this.glyph, required this.t});
  final String glyph;
  final double t;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment(0, 0.3 - t * 0.7),
      child: Transform.scale(
        scale: 0.9 + math.sin(t * math.pi) * 0.5,
        child: Text(glyph, style: const TextStyle(fontSize: 56)),
      ),
    );
  }
}
