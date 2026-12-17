import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'slime_color.dart';
import 'slime_physics.dart';

/// Which half of a surface a [SlimePainter] draws.
enum SlimeLayer {
  /// Shadow/glow, the rubber body, glitter, rim and gloss (behind content).
  back,

  /// Specular glints over the content. When the content is opaque (an
  /// image), the whole glossy finish is drawn here instead.
  front,
}

/// Paints a holographic rubber surface from a [SlimeSim].
class SlimePainter extends CustomPainter {
  SlimePainter({
    required this.sim,
    required this.color,
    required this.layer,
    this.glow = false,
    this.elevation = 1,
    this.glitter = true,
    this.alive = true,
    this.overlay = false,
    this.focus = false,
    this.focusColor = const Color(0xFF8C7CFF),
    this.ringColor,
    this.ringWidth = 0,
  }) : super(repaint: sim);

  final SlimeSim sim;
  final SlimeColor color;
  final SlimeLayer layer;
  final bool glow;
  final double elevation;
  final bool glitter;
  final bool alive;

  /// The content is opaque (e.g. an image): draw the finish on top of it.
  final bool overlay;
  final bool focus;
  final Color focusColor;
  final Color? ringColor;
  final double ringWidth;

  static const _white = Color(0xFFFFFFFF);
  static const _clear = Color(0x00FFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || sim.size != size) return;
    final path = sim.outline;
    final lip = (size.shortestSide * 0.075).clamp(2.5, 8.0);
    if (layer == SlimeLayer.back) {
      _paintBack(canvas, size, path, lip);
    } else {
      if (overlay) _paintFinish(canvas, size, path, lip, tint: true);
      _paintGlints(canvas, size, lip);
    }
  }

  // ------------------------------------------------------------------ back

  void _paintBack(Canvas canvas, Size size, Path path, double lip) {
    final w = size.width, h = size.height;

    // Drop shadow (light) or neon glow (dark).
    if (elevation > 0) {
      final e = elevation.clamp(0.0, 3.0);
      if (glow) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.colors.first.withValues(alpha: 0.28 * math.min(1.0, e))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 + 6 * e),
        );
      }
      canvas.drawPath(
        path.shift(Offset(0, 2 + 3 * e)),
        Paint()
          ..color = color.deep.withValues(alpha: (glow ? 0.5 : 0.26) * math.min(1.0, e))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + 4 * e),
      );
    }

    if (ringColor != null && ringWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringWidth * 2
          ..strokeJoin = StrokeJoin.round
          ..color = ringColor!,
      );
    }

    if (focus) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeJoin = StrokeJoin.round
          ..color = focusColor.withValues(alpha: 0.75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }

    // Thin dark contour just outside the edge, for definition on light pages.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = color.deep.withValues(alpha: glow ? 0.5 : 0.22),
    );

    // The rubber body: iridescent gradient.
    canvas.drawPath(path, Paint()..shader = _holoShader(size, color.opacity));

    canvas.save();
    canvas.clipPath(path);
    final bounds = (Offset.zero & size).inflate(48);
    // Depth: darker towards the bottom.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [
          _clear,
          color.deep.withValues(alpha: glow ? 0.28 : 0.16),
        ], [0.4, 1.0]),
    );
    // Soft inner light, as if light scatters inside the jelly.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w * 0.42, h * 0.38),
          math.max(w, h) * 0.75,
          [color.rim.withValues(alpha: glow ? 0.10 : 0.22), color.rim.withValues(alpha: 0)],
        ),
    );
    canvas.restore();

    if (!overlay) _paintFinish(canvas, size, path, lip, tint: false);
  }

  // --------------------------------------------------------------- finish

  /// Glitter, thick glossy lip, inset groove, inner shading, specular
  /// streaks and the bright outer edge.
  void _paintFinish(Canvas canvas, Size size, Path path, double lip, {required bool tint}) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipPath(path);

    if (tint) {
      canvas.drawPath(path, Paint()..shader = _holoShader(size, 0.22));
    }

    if (glitter) _paintGlitter(canvas, size, tint ? 0.75 : 1.0);

    // Thick translucent lip along the edge.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lip * 2
        ..color = color.rim.withValues(alpha: glow ? 0.16 : 0.26),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lip * 1.1
        ..color = color.rim.withValues(alpha: glow ? 0.18 : 0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, lip * 0.35),
    );

    // Inset groove: the inner edge of the lip, embossed.
    final sx = (w - 2 * lip) / w, sy = (h - 2 * lip) / h;
    if (sx > 0.2 && sy > 0.2) {
      final m = Float64List(16)
        ..[0] = sx
        ..[5] = sy
        ..[10] = 1
        ..[12] = w / 2 * (1 - sx)
        ..[13] = h / 2 * (1 - sy)
        ..[15] = 1;
      final inset = path.transform(m);
      canvas.drawPath(
        inset.shift(const Offset(0.8, 1.3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = color.deep.withValues(alpha: glow ? 0.45 : 0.22),
      );
      canvas.drawPath(
        inset,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = color.rim.withValues(alpha: glow ? 0.45 : 0.8),
      );
    }

    // Inner shading on the bottom-right, so the rubber reads as thick.
    canvas.drawPath(
      path.shift(const Offset(-1.5, -2.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = color.deep.withValues(alpha: glow ? 0.35 : 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    _paintStreaks(canvas, size, lip);
    canvas.restore();

    // Bright glossy outer edge.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w, h), [
          _white.withValues(alpha: glow ? 0.75 : 0.95),
          color.rim.withValues(alpha: 0.65),
          color.rim.withValues(alpha: glow ? 0.25 : 0.4),
        ], [0.0, 0.5, 1.0]),
    );
  }

  Shader _holoShader(Size size, double alpha) {
    final w = size.width, h = size.height;
    final t = alive ? sim.time : 0.0;
    final tilt = sim.tilt;
    final angle = 0.72 + tilt.dx * 0.35 + (alive ? math.sin(t * 0.35) * 0.1 : 0);
    final dir = Offset(math.cos(angle), math.sin(angle));
    final span = (w + h) * 0.3 + 12;
    final shift = (alive ? t * 0.05 : 0) + tilt.dy * 0.18 + tilt.dx * 0.1;
    final center = Offset(w / 2, h / 2) + dir * (span * 2 * shift);
    final colors = [for (final c in color.colors) c.withValues(alpha: c.a * alpha)];
    final stops = [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)];
    return ui.Gradient.linear(center - dir * span, center + dir * span, colors, stops, TileMode.mirror);
  }

  void _paintGlitter(Canvas canvas, Size size, double alphaScale) {
    final g = sim.glitter;
    if (g == null) return;
    final w = size.width, h = size.height;
    final t = sim.time;
    final tilt = sim.tilt;
    final pdx = tilt.dx * 1.5, pdy = tilt.dy * 1.5;
    final counts = g.counts..fillRange(0, 6, 0);
    final dots = g.dots;
    for (var i = 0; i < g.dotCount; i++) {
      final o = i * 5;
      final tw = alive ? 0.5 + 0.5 * math.sin(t * dots[o + 4] + dots[o + 3]) : 0.5 + 0.5 * math.sin(dots[o + 3]);
      final level = tw < 0.45 ? 0 : (tw < 0.85 ? 1 : 2);
      final b = level * 2 + (dots[o + 2] > 0.5 ? 1 : 0);
      final buf = g.buffers[b];
      final c = counts[b]++;
      buf[c * 2] = dots[o] * w + pdx;
      buf[c * 2 + 1] = dots[o + 1] * h + pdy;
    }
    const levelAlpha = [0.16, 0.42, 0.85];
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var b = 0; b < 6; b++) {
      final c = counts[b];
      if (c == 0) continue;
      paint
        ..color = color.glitter.withValues(alpha: levelAlpha[b ~/ 2] * alphaScale)
        ..strokeWidth = b.isOdd ? 2.0 : 1.2;
      canvas.drawRawPoints(ui.PointMode.points, Float32List.sublistView(g.buffers[b], 0, c * 2), paint);
    }

    // Star sparkles with a soft colored halo.
    final stars = g.stars;
    final glowPaint = Paint();
    final starPaint = Paint();
    for (var i = 0; i < g.starCount; i++) {
      final o = i * 6;
      final raw = alive ? 0.5 + 0.5 * math.sin(t * stars[o + 4] + stars[o + 3]) : 0.7;
      final tw = raw * raw * raw;
      final r = stars[o + 2] * (0.45 + 0.75 * tw);
      final a = (0.3 + 0.7 * tw) * alphaScale;
      final c = Offset(stars[o] * w + tilt.dx * 3, stars[o + 1] * h + tilt.dy * 3);
      final tintColor = Color.lerp(color.colors.first, color.colors.last, stars[o + 5])!;
      glowPaint
        ..color = Color.lerp(tintColor, _white, 0.3)!.withValues(alpha: 0.55 * a)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.7);
      canvas.drawCircle(c, r * 0.9, glowPaint);
      starPaint.color = color.glitter.withValues(alpha: a);
      canvas.drawPath(_star(c, r), starPaint);
    }
  }

  static Path _star(Offset c, double r) {
    final s = r * 0.16;
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + s, c.dy - s, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + s, c.dy + s, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - s, c.dy + s, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - s, c.dy - s, c.dx, c.dy - r)
      ..close();
  }

  /// Long white reflections that hug the left and top edges (they follow
  /// the wobble because they are built from the deformed outline).
  void _paintStreaks(Canvas canvas, Size size, double lip) {
    final w = size.width, h = size.height;
    final inset = lip * 0.55 + 1.2;
    final leftEnd = math.min(w * 0.5, w * 0.1 + 240);

    final left = _edgeRun(inset, (x, y, nx, ny) => nx < -0.55 && y > h * 0.16 && y < h * 0.74);
    if (left != null) {
      canvas.drawPath(
        left.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = (lip * 0.6).clamp(1.4, 4.0)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.9)
          ..shader = ui.Gradient.linear(Offset(0, left.minY), Offset(0, left.maxY), [
            _white.withValues(alpha: 0),
            _white.withValues(alpha: glow ? 0.6 : 0.85),
            _white.withValues(alpha: glow ? 0.5 : 0.75),
            _white.withValues(alpha: 0),
          ], [0.0, 0.25, 0.65, 1.0]),
      );
    }

    final top = _edgeRun(inset, (x, y, nx, ny) => ny < -0.6 && x > w * 0.1 && x < leftEnd);
    if (top != null) {
      canvas.drawPath(
        top.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = (lip * 0.45).clamp(1.2, 3.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8)
          ..shader = ui.Gradient.linear(Offset(top.minX, 0), Offset(top.maxX, 0), [
            _white.withValues(alpha: 0),
            _white.withValues(alpha: glow ? 0.5 : 0.7),
            _white.withValues(alpha: 0),
          ], [0.0, 0.3, 1.0]),
      );
    }
  }

  _Run? _edgeRun(double inset, bool Function(double x, double y, double nx, double ny) include) {
    final m = sim.sampleCount;
    if (m == 0) return null;
    var bestStart = -1, bestLen = 0, start = -1;
    for (var j = 0; j <= m; j++) {
      var ok = false;
      if (j < m) {
        final p = sim.samplePoint(j);
        final n = sim.sampleNormal(j);
        ok = include(p.dx, p.dy, n.dx, n.dy);
      }
      if (ok && start < 0) start = j;
      if (!ok && start >= 0) {
        if (j - start > bestLen) {
          bestLen = j - start;
          bestStart = start;
        }
        start = -1;
      }
    }
    if (bestLen < 3) return null;
    final path = Path();
    var minX = double.infinity, maxX = -double.infinity, minY = double.infinity, maxY = -double.infinity;
    for (var k = 0; k < bestLen; k++) {
      final j = bestStart + k;
      final p = sim.samplePoint(j);
      final n = sim.sampleNormal(j);
      final x = p.dx - n.dx * inset, y = p.dy - n.dy * inset;
      if (k == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      minX = math.min(minX, x);
      maxX = math.max(maxX, x);
      minY = math.min(minY, y);
      maxY = math.max(maxY, y);
    }
    return _Run(path, minX, maxX, minY, maxY == minY ? minY + 1 : maxY);
  }

  // --------------------------------------------------------------- glints

  void _paintGlints(Canvas canvas, Size size, double lip) {
    final m = sim.sampleCount;
    if (m == 0) return;
    // Sample whose normal points most towards the top-left.
    var best = 0;
    var bestDot = -double.infinity;
    for (var j = 0; j < m; j++) {
      final n = sim.sampleNormal(j);
      final d = -n.dx - n.dy;
      if (d > bestDot) {
        bestDot = d;
        best = j;
      }
    }
    final p = sim.samplePoint(best);
    final n = sim.sampleNormal(best);
    final r = (size.shortestSide * 0.085).clamp(2.5, 5.0);
    final c = p - n * (lip * 0.7 + r * 0.6);
    final t = alive ? sim.time : 0.0;
    final pulse = alive ? 0.85 + 0.15 * math.sin(t * 1.7) : 1.0;
    canvas.drawCircle(
      c,
      r * 0.9,
      Paint()
        ..color = _white.withValues(alpha: 0.5 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.6),
    );
    canvas.drawPath(_star(c, r * 1.25 * pulse), Paint()..color = _white.withValues(alpha: 0.95));
  }

  @override
  bool shouldRepaint(SlimePainter old) =>
      old.sim != sim ||
      old.color != color ||
      old.layer != layer ||
      old.glow != glow ||
      old.elevation != elevation ||
      old.glitter != glitter ||
      old.alive != alive ||
      old.overlay != overlay ||
      old.focus != focus ||
      old.focusColor != focusColor ||
      old.ringColor != ringColor ||
      old.ringWidth != ringWidth;
}

class _Run {
  _Run(this.path, this.minX, this.maxX, this.minY, this.maxY);
  final Path path;
  final double minX, maxX, minY, maxY;
}

/// Clips content to the current deformed outline.
class SlimeClipper extends CustomClipper<Path> {
  SlimeClipper(this.sim) : super(reclip: sim);
  final SlimeSim sim;

  @override
  Path getClip(Size size) {
    if (sim.size != size) {
      return Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(sim.radius)));
    }
    return sim.outline;
  }

  @override
  bool shouldReclip(SlimeClipper oldClipper) => oldClipper.sim != sim;
}
