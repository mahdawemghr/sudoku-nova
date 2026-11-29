import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:sudoku/core/theme/app_colors.dart';

/// The app's shared backdrop: two soft neon glows drifting slowly over a
/// faint 3×3 Sudoku grid. Wrap a screen's (transparent) Scaffold in it so
/// every page feels like the same place.
class NovaPage extends StatelessWidget {
  final Widget child;

  const NovaPage({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.appColors.background,
      child: Stack(
        children: [
          const Positioned.fill(child: _NovaBackdrop()),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// Width-capped, centered column for content on wide windows (tablets,
/// desktop browsers) so pages don't stretch edge to edge.
class NovaContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const NovaContent({super.key, required this.child, this.maxWidth = 560});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}

class _NovaBackdrop extends StatefulWidget {
  const _NovaBackdrop();

  @override
  State<_NovaBackdrop> createState() => _NovaBackdropState();
}

class _NovaBackdropState extends State<_NovaBackdrop>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(0);
  Ticker? _ticker;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = !MediaQuery.disableAnimationsOf(context);
    if (animate && _ticker == null) {
      _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6)
        ..start();
    } else if (!animate && _ticker != null) {
      _ticker!.dispose();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _BackdropPainter(
            time: _time,
            glowA: colors.primaryNeon,
            glowB: colors.accentPurple,
            line: colors.border,
            strength: dark ? 1.0 : 0.55,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  final ValueNotifier<double> time;
  final Color glowA;
  final Color glowB;
  final Color line;
  final double strength;

  _BackdropPainter({
    required this.time,
    required this.glowA,
    required this.glowB,
    required this.line,
    required this.strength,
  }) : super(repaint: time);

  void _glow(Canvas canvas, Offset c, double r, Color color, double alpha) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: alpha * strength), color.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final t = time.value;
    // Own layer, so the bottom fade (dstOut) only erases what we drew here.
    canvas.saveLayer(Offset.zero & size, Paint());

    // Two glows on slow, out-of-sync orbits — never quite repeating.
    final r = math.max(w, h) * 0.55;
    _glow(
      canvas,
      Offset(w * (0.15 + 0.08 * math.sin(t * 0.11)), h * (0.12 + 0.05 * math.cos(t * 0.09))),
      r,
      glowA,
      0.16,
    );
    _glow(
      canvas,
      Offset(w * (0.9 + 0.07 * math.cos(t * 0.08)), h * (0.78 + 0.06 * math.sin(t * 0.12))),
      r * 0.9,
      glowB,
      0.13,
    );

    // A huge, faint Sudoku grid: 9 thin cells per side, every third line a
    // little stronger. Sized off the width so it reads as a pattern.
    final cell = math.max(w, 360.0) / 7;
    final thin = Paint()
      ..color = line.withValues(alpha: 0.10 * strength)
      ..strokeWidth = 0.6;
    final thick = Paint()
      ..color = line.withValues(alpha: 0.22 * strength)
      ..strokeWidth = 1;
    final drift = (t * 4) % (cell * 3); // creeps upward, loops per 3 cells
    for (var i = -1; i * cell < w + cell; i++) {
      final x = i * cell;
      canvas.drawLine(Offset(x, 0), Offset(x, h), i % 3 == 0 ? thick : thin);
    }
    for (var j = -3; j * cell - drift < h + cell; j++) {
      final y = j * cell - drift;
      canvas.drawLine(Offset(0, y), Offset(w, y), j % 3 == 0 ? thick : thin);
    }

    // Fade the grid out toward the bottom so content stays the focus.
    final fade = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(
      fade,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0x99000000)],
        ).createShader(fade),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) =>
      old.glowA != glowA ||
      old.glowB != glowB ||
      old.line != line ||
      old.strength != strength;
}
