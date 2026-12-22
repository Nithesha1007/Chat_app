import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

/// Three overlapping circles (lavender, cream, tan) - the brand motif.
class BrandCircles extends StatelessWidget {
  const BrandCircles({super.key, this.size = 240, this.child});

  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final d = size * 0.6;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned(
            left: size * 0.36,
            top: 0,
            child: _circle(d, AppColors.lavender),
          ),
          Positioned(
            left: 0,
            top: size * 0.2,
            child: _circle(d, AppColors.cream, border: AppColors.tan),
          ),
          Positioned(
            left: size * 0.36,
            top: size * 0.4,
            child: _circle(d, AppColors.tan),
          ),
          if (child != null) Center(child: child),
        ],
      ),
    );
  }

  Widget _circle(double d, Color color, {Color? border}) {
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: border == null
            ? null
            : Border.all(color: border.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
    );
  }
}
