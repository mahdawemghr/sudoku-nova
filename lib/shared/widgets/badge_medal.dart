import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sudoku/core/theme/app_colors.dart';

/// A round medal: metallic [color] when earned, grey with a progress arc
/// toward the next tier when not.
class BadgeMedal extends StatelessWidget {
  final IconData icon;

  /// Tier color; null means nothing earned yet.
  final Color? color;

  /// 0–1 progress toward the next tier, drawn as an arc around the medal.
  final double progress;

  final double size;

  const BadgeMedal({
    super.key,
    required this.icon,
    this.color,
    this.progress = 0,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final earned = color != null;
    final metal = color ?? colors.textDisabled;
    final dark = Color.lerp(metal, Colors.black, 0.45)!;
    final light = Color.lerp(metal, Colors.white, 0.45)!;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ArcPainter(
          progress: progress.clamp(0, 1),
          track: colors.border,
          fill: earned ? light : colors.primaryNeon,
        ),
        child: Padding(
          padding: EdgeInsets.all(size * 0.09),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: earned
                  ? RadialGradient(
                      center: const Alignment(-0.35, -0.45),
                      radius: 1.1,
                      colors: [light, metal, dark],
                      stops: const [0, 0.45, 1],
                    )
                  : null,
              color: earned ? null : colors.surfaceVariant,
              border: Border.all(
                color: earned ? light : colors.border,
                width: size * 0.035,
              ),
              boxShadow: earned
                  ? [
                      BoxShadow(
                        color: metal.withValues(alpha: 0.45),
                        blurRadius: size * 0.3,
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              size: size * 0.42,
              color: earned ? dark : colors.textDisabled,
              shadows: earned
                  ? [
                      Shadow(
                        color: light.withValues(alpha: 0.8),
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color fill;

  _ArcPainter({
    required this.progress,
    required this.track,
    required this.fill,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final stroke = size.width * 0.05;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      paint..color = fill,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) =>
      old.progress != progress || old.track != track || old.fill != fill;
}
