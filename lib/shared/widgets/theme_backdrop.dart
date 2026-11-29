import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:sudoku/core/theme/board_themes.dart';

/// Animated scenery for a [BoardTheme], drawn behind content. Fills its
/// parent. Freezes on the first frame when the system asks to reduce motion
/// or when [animate] is false.
class ThemeBackdrop extends StatefulWidget {
  final BoardTheme theme;
  final bool animate;

  /// Scales how strongly the effect shows (1 = full, for the game screen).
  final double intensity;

  const ThemeBackdrop({
    super.key,
    required this.theme,
    this.animate = true,
    this.intensity = 1,
  });

  @override
  State<ThemeBackdrop> createState() => _ThemeBackdropState();
}

class _ThemeBackdropState extends State<ThemeBackdrop>
    with SingleTickerProviderStateMixin {
  // Seconds since start; painters derive every position from this, so
  // nothing ever "jumps" when an animation would otherwise loop.
  final ValueNotifier<double> _time = ValueNotifier(0);
  Ticker? _ticker;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(ThemeBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  void _syncTicker() {
    final shouldRun = widget.animate &&
        widget.theme.effect != ThemeEffect.none &&
        !MediaQuery.disableAnimationsOf(context);
    if (shouldRun && _ticker == null) {
      final start = _time.value;
      _ticker = createTicker(
        (elapsed) => _time.value = start + elapsed.inMicroseconds / 1e6,
      )..start();
    } else if (!shouldRun && _ticker != null) {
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
    final palette = widget.theme.palette(Theme.of(context).brightness);
    final painter = switch (widget.theme.effect) {
      ThemeEffect.none => null,
      ThemeEffect.synthwave => _SynthwavePainter(_time, palette, widget.intensity),
      ThemeEffect.matrixRain => _MatrixPainter(_time, palette, widget.intensity),
      ThemeEffect.aurora => _AuroraPainter(_time, palette, widget.intensity),
      ThemeEffect.embers => _EmberPainter(_time, palette, widget.intensity),
      ThemeEffect.goldRush => _GoldRushPainter(_time, palette, widget.intensity),
    };
    return IgnorePointer(
      child: RepaintBoundary(
        // Painters draw freely (glyphs, glows); keep it all inside the box.
        child: ClipRect(
          child: CustomPaint(painter: painter, child: const SizedBox.expand()),
        ),
      ),
    );
  }
}

/// Shared plumbing: repaint on every tick, deterministic "random" numbers.
abstract class _EffectPainter extends CustomPainter {
  final ValueNotifier<double> time;
  final ThemePalette p;
  final double intensity;

  _EffectPainter(this.time, this.p, this.intensity) : super(repaint: time);

  double get t => time.value;

  /// Stable pseudo-random value in [0, 1) for particle [i], channel [k].
  static double rnd(int i, int k) {
    final v = math.sin(i * 127.1 + k * 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  bool shouldRepaint(covariant _EffectPainter old) =>
      old.p != p || old.intensity != intensity;
}

// ---------------------------------------------------------------------------
// Synthwave: striped sunset on the horizon, a grid floor rolling toward you,
// and a sprinkle of stars.
// ---------------------------------------------------------------------------
class _SynthwavePainter extends _EffectPainter {
  _SynthwavePainter(super.time, super.p, super.intensity);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Low horizon: on the game screen the sun must sit below the controls,
    // not behind their labels.
    final horizon = h * 0.86;
    final k = intensity;

    // Stars.
    final star = Paint()..color = p.secondary;
    for (var i = 0; i < 50; i++) {
      final twinkle = 0.5 + 0.5 * math.sin(t * (1 + _EffectPainter.rnd(i, 3)) + i);
      star.color = p.secondary.withValues(alpha: 0.35 * twinkle * k);
      canvas.drawCircle(
        Offset(_EffectPainter.rnd(i, 1) * w, _EffectPainter.rnd(i, 2) * horizon * 0.8),
        0.6 + _EffectPainter.rnd(i, 4) * 1.2,
        star,
      );
    }

    // Sun: hot pink to orange, cut by horizontal stripes near its base.
    final r = math.min(w * 0.24, h * 0.3);
    final c = Offset(w * 0.5, horizon);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, w, horizon));
    final sunRect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r * 1.6,
      Paint()
        ..color = p.primary.withValues(alpha: 0.10 * k)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            p.hint.withValues(alpha: 0.55 * k),
            p.primary.withValues(alpha: 0.45 * k),
          ],
        ).createShader(sunRect),
    );
    final gap = Paint()..color = p.background;
    for (var i = 0; i < 6; i++) {
      final y = horizon - r * 0.08 - i * r * 0.13;
      canvas.drawRect(Rect.fromLTWH(0, y, w, 2.5 + (5 - i) * 0.9), gap);
    }
    canvas.restore();

    // Grid floor.
    final line = Paint()
      ..strokeWidth = 1.2
      ..color = p.primary.withValues(alpha: 0.45 * k);
    canvas.drawLine(Offset(0, horizon), Offset(w, horizon), line);
    const rows = 10;
    for (var i = 0; i < rows; i++) {
      final f = ((i + t * 0.8) % rows) / rows; // 0 at horizon → 1 at bottom
      final y = horizon + (h - horizon) * f * f;
      line.color = p.primary.withValues(alpha: 0.45 * f * k);
      canvas.drawLine(Offset(0, y), Offset(w, y), line);
    }
    line.color = p.primary.withValues(alpha: 0.3 * k);
    for (var i = -8; i <= 8; i++) {
      canvas.drawLine(
        Offset(w / 2 + i * w * 0.02, horizon),
        Offset(w / 2 + i * w * 0.16, h),
        line,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Matrix: columns of glyphs falling at different speeds with bright heads.
// ---------------------------------------------------------------------------
class _MatrixPainter extends _EffectPainter {
  _MatrixPainter(super.time, super.p, super.intensity);

  // Digits and code symbols only: every platform's monospace font has them,
  // unlike katakana, which renders as empty boxes on the web.
  static const _glyphs = '0123456789ABCDEF<>=+*:#';
  static const double _cell = 16;
  static const int _trail = 14;

  // Glyph images cached per color step; text layout every frame is costly.
  static final Map<String, TextPainter> _cache = {};

  TextPainter _glyph(int index, Color color) {
    final key = '$index:${color.toARGB32()}';
    return _cache.putIfAbsent(key, () {
      return TextPainter(
        text: TextSpan(
          text: _glyphs[index],
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontFamily: 'monospace',
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (_cache.length > 600) _cache.clear();
    final cols = (size.width / _cell).ceil();
    final rows = (size.height / _cell).ceil() + _trail;
    for (var col = 0; col < cols; col++) {
      final speed = 4 + _EffectPainter.rnd(col, 1) * 7; // rows per second
      final head = (t * speed + _EffectPainter.rnd(col, 2) * rows) % rows;
      final headRow = head.floor();
      for (var j = 0; j < _trail; j++) {
        final row = headRow - j;
        if (row < 0) continue;
        final y = row * _cell;
        if (y > size.height) continue;
        // Bright head, fading tail; quantized so the glyph cache stays small.
        final fade = j == 0 ? 1.0 : ((1 - j / _trail) * 4).round() / 4 * 0.6;
        if (fade <= 0) continue;
        final base = j == 0 ? p.secondary : p.primary;
        final color = base.withValues(alpha: fade * 0.55 * intensity);
        // Glyphs flicker: each cell changes symbol a few times a second.
        final g = ((_EffectPainter.rnd(col * 97 + row, (t * 3).floor()) *
                    _glyphs.length)
                .floor()) %
            _glyphs.length;
        _glyph(g, color).paint(canvas, Offset(col * _cell + 2, y));
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Arctic: three drifting aurora ribbons and falling snow.
// ---------------------------------------------------------------------------
class _AuroraPainter extends _EffectPainter {
  _AuroraPainter(super.time, super.p, super.intensity);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final k = intensity;

    // One ribbon peeks above the header; two glow low on the horizon, in the
    // open space under the number pad, where the board doesn't cover them.
    final ribbons = [p.secondary, p.primary, p.hint];
    const heights = [0.04, 0.84, 0.93];
    for (var i = 0; i < ribbons.length; i++) {
      final path = Path();
      final baseY = h * heights[i];
      final amp = h * 0.05;
      path.moveTo(0, baseY);
      for (double x = 0; x <= w; x += 8) {
        final y = baseY +
            amp * math.sin(x / w * math.pi * 2 + t * (0.25 + i * 0.1) + i) +
            amp * 0.5 * math.sin(x / w * math.pi * 5 - t * 0.4);
        path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * 0.06
          ..strokeCap = StrokeCap.round
          ..color = ribbons[i].withValues(alpha: 0.30 * k)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
      );
    }

    final flake = Paint();
    for (var i = 0; i < 70; i++) {
      final speed = 18 + _EffectPainter.rnd(i, 1) * 30; // px per second
      final y = (t * speed + _EffectPainter.rnd(i, 2) * h) % (h + 10) - 5;
      final x = _EffectPainter.rnd(i, 3) * w +
          math.sin(t * 0.8 + i) * 10 * _EffectPainter.rnd(i, 4);
      final r = 0.8 + _EffectPainter.rnd(i, 5) * 1.8;
      flake.color = p.secondary.withValues(alpha: (0.25 + 0.4 * _EffectPainter.rnd(i, 6)) * k);
      canvas.drawCircle(Offset(x, y), r, flake);
    }
  }
}

// ---------------------------------------------------------------------------
// Inferno: a heat glow along the bottom and embers floating up, shrinking
// and cooling as they rise.
// ---------------------------------------------------------------------------
class _EmberPainter extends _EffectPainter {
  _EmberPainter(super.time, super.p, super.intensity);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final k = intensity;

    final glow = Rect.fromLTWH(-w * 0.2, h * 0.55, w * 1.4, h * 0.9);
    final pulse = 0.85 + 0.15 * math.sin(t * 1.3);
    canvas.drawOval(
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [
            p.primary.withValues(alpha: 0.28 * pulse * k),
            p.primary.withValues(alpha: 0),
          ],
        ).createShader(glow),
    );

    final ember = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    for (var i = 0; i < 55; i++) {
      final life = 4 + _EffectPainter.rnd(i, 1) * 5; // seconds to cross
      final phase = ((t + _EffectPainter.rnd(i, 2) * life) % life) / life; // 0→1
      final y = h * (1.02 - phase * 1.05);
      final x = _EffectPainter.rnd(i, 3) * w +
          math.sin(t * (1 + _EffectPainter.rnd(i, 4)) + i) * 18 * phase;
      final r = (2.8 - phase * 2.2) * (0.6 + _EffectPainter.rnd(i, 5));
      final color = Color.lerp(p.secondary, p.primary, phase)!;
      ember.color = color.withValues(alpha: (1 - phase) * 0.8 * k);
      canvas.drawCircle(Offset(x, y), r.clamp(0.4, 4), ember);
    }
  }
}

// ---------------------------------------------------------------------------
// Royal Gold: gold leaf tumbling down and flashing as it catches the light,
// soft gold dust drifting up, and little four-point glints.
// ---------------------------------------------------------------------------
class _GoldRushPainter extends _EffectPainter {
  _GoldRushPainter(super.time, super.p, super.intensity);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final k = intensity;
    final rnd = _EffectPainter.rnd;

    // Warm glow pooling at the bottom, like light off a pile of treasure.
    final pool = Rect.fromLTWH(-w * 0.3, h * 0.7, w * 1.6, h * 0.6);
    canvas.drawOval(
      pool,
      Paint()
        ..shader = RadialGradient(
          colors: [
            p.primary.withValues(alpha: 0.22 * k),
            p.primary.withValues(alpha: 0),
          ],
        ).createShader(pool),
    );

    // Gold dust: big soft specks rising slowly.
    final dust = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    for (var i = 0; i < 18; i++) {
      final speed = 8 + rnd(i, 1) * 14;
      final y = h - ((t * speed + rnd(i, 2) * h) % (h + 40)) + 20;
      final x = rnd(i, 3) * w + math.sin(t * 0.5 + i) * 14;
      dust.color = p.primary.withValues(alpha: (0.10 + 0.12 * rnd(i, 4)) * k);
      canvas.drawCircle(Offset(x, y), 3 + rnd(i, 5) * 6, dust);
    }

    // Gold leaf: flat pieces that tumble as they fall. Their width follows
    // cos(spin), so they flash bright when they face you and go thin and
    // dark edge-on — that flicker is what makes them read as metal.
    final leaf = Paint();
    final glint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.2;
    for (var i = 0; i < 46; i++) {
      final speed = 22 + rnd(i, 6) * 34; // px per second
      final y = (t * speed + rnd(i, 7) * h) % (h + 20) - 10;
      final x = rnd(i, 8) * w + math.sin(t * (0.6 + rnd(i, 9)) + i) * 22;
      final spin = t * (1.5 + rnd(i, 10) * 3) + i;
      final face = math.cos(spin).abs(); // 0 = edge-on, 1 = facing you
      final s = 2.5 + rnd(i, 11) * 3.5;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(spin * 0.35 + i);
      leaf.color = Color.lerp(p.primary, p.secondary, face)!
          .withValues(alpha: (0.35 + 0.6 * face) * k);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: s * 2 * (0.15 + 0.85 * face),
            height: s * 1.3,
          ),
          const Radius.circular(1),
        ),
        leaf,
      );
      canvas.restore();

      // A leaf facing you dead-on throws a tiny star of light.
      if (face > 0.93) {
        final g = (face - 0.93) / 0.07 * 5;
        glint.color = p.secondary.withValues(alpha: 0.9 * k);
        canvas.drawLine(Offset(x - g, y), Offset(x + g, y), glint);
        canvas.drawLine(Offset(x, y - g), Offset(x, y + g), glint);
      }
    }

    // Twinkling four-point glints scattered across the scene.
    final spark = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.3;
    for (var i = 0; i < 30; i++) {
      final tw = math.sin(t * (1.4 + rnd(i, 12) * 2.2) + i * 2.1);
      if (tw <= 0.2) continue;
      final c = Offset(rnd(i, 13) * w, rnd(i, 14) * h);
      final s = (2 + rnd(i, 15) * 5) * tw;
      spark.color = p.secondary.withValues(alpha: 0.8 * tw * k);
      canvas.drawLine(c.translate(-s, 0), c.translate(s, 0), spark);
      canvas.drawLine(c.translate(0, -s), c.translate(0, s), spark);
      canvas.drawCircle(c, 1.1 * tw, spark);
    }
  }
}

/// A band of light that sweeps diagonally across a board's border (and,
/// faintly, its face) every few seconds — the "polished metal" touch for
/// themes with [BoardTheme.shimmer]. Fills its parent; draw it on top.
class BoardShimmer extends StatefulWidget {
  final Color color;
  final double borderRadius;

  const BoardShimmer({super.key, required this.color, this.borderRadius = 0});

  @override
  State<BoardShimmer> createState() => _BoardShimmerState();
}

class _BoardShimmerState extends State<BoardShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ShimmerPainter(_c, widget.color, widget.borderRadius),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  final Animation<double> anim;
  final Color color;
  final double radius;

  _ShimmerPainter(this.anim, this.color, this.radius) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    // Sweep during the first 45% of each cycle, then rest.
    final v = anim.value / 0.45;
    if (v >= 1) return;
    // Ease so the band glides in and out instead of moving at a flat pace.
    final e = Curves.easeInOutCubic.transform(v);
    final x = -1.6 + e * 3.2; // band center: off-left → off-right
    // A narrow, near-white core with a gold edge reads as light glancing
    // off metal; a wide soft band would just look like the board dimming.
    final hot = Color.lerp(color, Colors.white, 0.6)!;
    final band = LinearGradient(
      begin: Alignment(x - 0.9, -1),
      end: Alignment(x + 0.9, 1),
      stops: const [0.38, 0.47, 0.5, 0.53, 0.62],
      colors: [
        color.withValues(alpha: 0),
        color.withValues(alpha: 0.7),
        hot,
        color.withValues(alpha: 0.7),
        color.withValues(alpha: 0),
      ],
    );
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius));

    // Bright streak running along the border...
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..shader = band.createShader(rect),
    );
    // ...and a faint sheen across the face, kept light so numbers stay crisp.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: band.begin,
          end: band.end,
          stops: const [0.4, 0.5, 0.6],
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0.16),
            color.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _ShimmerPainter old) =>
      old.color != color || old.radius != radius;
}
