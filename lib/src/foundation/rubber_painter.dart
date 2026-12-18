import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'rubber_color.dart';
import 'rubber_physics.dart';
import 'rubber_surface.dart';

/// Which half of a surface a [RubberPainter] draws.
enum RubberLayer {
  /// Shadow/glow, the rubber body, texture, lip and highlights (behind content).
  back,

  /// Specular glints over the content. When the content is opaque (an
  /// image), the whole finish is drawn here instead.
  front,
}

/// Paints a rubber surface from a [RubberSim].
class RubberPainter extends CustomPainter {
  RubberPainter({
    required this.sim,
    required this.color,
    required this.layer,
    this.texture = RubberTexture.glitter,
    this.finish = RubberFinish.glossy,
    this.glow = false,
    this.elevation = 1,
    this.alive = true,
    this.overlay = false,
    this.focus = false,
    this.focusColor = const Color(0xFF8C7CFF),
    this.ringColor,
    this.ringWidth = 0,
    this.inset = false,
    this.surfaceOpacity = 1,
  }) : super(repaint: sim);

  final RubberSim sim;
  final RubberColor color;
  final RubberLayer layer;
  final RubberTexture texture;
  final RubberFinish finish;
  final bool glow;
  final double elevation;
  final bool alive;

  /// The content is opaque (e.g. an image): draw the finish on top of it.
  final bool overlay;
  final bool focus;
  final Color focusColor;
  final Color? ringColor;
  final double ringWidth;

  /// Paint a recessed well (inputs, tracks) instead of raised rubber.
  final bool inset;

  /// Fades the whole surface (0 = invisible, content stays visible).
  final double surfaceOpacity;

  static const _white = Color(0xFFFFFFFF);
  static const _clear = Color(0x00FFFFFF);

  /// How strong reflections are for this finish (glossy 1, satin ~0.45, matte 0).
  double get _shine => switch (finish) {
    RubberFinish.glossy => 1.0,
    RubberFinish.satin => 0.45,
    RubberFinish.matte => 0.0,
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || sim.size != size) return;
    if (surfaceOpacity <= 0.002) return;
    final fade = surfaceOpacity < 0.998;
    if (fade) {
      canvas.saveLayer(
        (Offset.zero & size).inflate(48),
        Paint()..color = Color.fromRGBO(0, 0, 0, surfaceOpacity),
      );
    }
    final path = sim.outline;
    final lip = (size.shortestSide * 0.075).clamp(2.5, 8.0);
    if (inset) {
      if (layer == RubberLayer.back) _paintWell(canvas, size, path);
    } else if (layer == RubberLayer.back) {
      _paintBack(canvas, size, path, lip);
    } else {
      if (overlay) _paintFinish(canvas, size, path, lip, tint: true);
      _paintGlints(canvas, size, lip);
    }
    if (fade) canvas.restore();
  }

  // ------------------------------------------------------------------ well

  /// A recessed channel pressed into the page: tinted floor, inner shadow
  /// under the top-left edge and light catching the lower lip.
  void _paintWell(Canvas canvas, Size size, Path path) {
    final h = size.height;
    _paintRings(canvas, path);
    // On dark pages the floor is lifted slightly so the recess reads against the page.
    canvas.drawPath(
      path,
      Paint()
        ..color = glow
            ? color.rim.withValues(alpha: 0.07)
            : color.deep.withValues(alpha: 0.075),
    );
    canvas.drawPath(
      path,
      Paint()..shader = _holoShader(size, glow ? 0.3 : 0.2),
    );
    canvas.save();
    canvas.clipPath(path);
    texture.paint(
      canvas,
      RubberTextureContext(
        sim,
        size: size,
        color: color,
        alive: alive,
        dark: glow,
        strength: 0.5,
      ),
    );
    final bounds = (Offset.zero & size).inflate(30);
    Path hole(Offset shift) => Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds)
      ..addPath(path, shift);
    canvas.drawPath(
      hole(const Offset(1.5, 3)),
      Paint()
        ..color = color.deep.withValues(alpha: glow ? 0.85 : 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );
    canvas.drawPath(
      hole(const Offset(0.4, 1)),
      Paint()
        ..color = color.deep.withValues(alpha: glow ? 0.6 : 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8),
    );
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          [
            color.deep.withValues(alpha: glow ? 0.4 : 0.14),
            color.deep.withValues(alpha: 0),
            (glow ? color.rim : _white).withValues(alpha: glow ? 0.34 : 0.95),
          ],
          [0.0, 0.45, 1.0],
        ),
    );
  }

  void _paintRings(Canvas canvas, Path path) {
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
            ..color = color.colors.first.withValues(
              alpha:
                  (finish == RubberFinish.matte ? 0.16 : 0.28) *
                  math.min(1.0, e),
            )
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 + 6 * e),
        );
      }
      canvas.drawPath(
        path.shift(Offset(0, 2 + 3 * e)),
        Paint()
          ..color = color.deep.withValues(
            alpha: (glow ? 0.5 : 0.26) * math.min(1.0, e),
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + 4 * e),
      );
    }

    _paintRings(canvas, path);

    // Thin dark contour just outside the edge, for definition on light pages.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = color.deep.withValues(alpha: glow ? 0.5 : 0.22),
    );

    // The rubber body (matte rubber is fully opaque).
    final opacity = finish == RubberFinish.matte ? 1.0 : color.opacity;
    canvas.drawPath(path, Paint()..shader = _holoShader(size, opacity));

    canvas.save();
    canvas.clipPath(path);
    final bounds = (Offset.zero & size).inflate(48);
    // Depth: darker towards the bottom.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          [_clear, color.deep.withValues(alpha: glow ? 0.28 : 0.16)],
          [0.4, 1.0],
        ),
    );
    // Soft inner light, as if light scatters inside the rubber.
    final inner = switch (finish) {
      RubberFinish.glossy => glow ? 0.10 : 0.22,
      RubberFinish.satin => glow ? 0.12 : 0.26,
      RubberFinish.matte => glow ? 0.05 : 0.12,
    };
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w * 0.42, h * 0.38),
          math.max(w, h) * 0.75,
          [color.rim.withValues(alpha: inner), color.rim.withValues(alpha: 0)],
        ),
    );
    canvas.restore();

    if (!overlay) _paintFinish(canvas, size, path, lip, tint: false);
  }

  // --------------------------------------------------------------- finish

  /// Texture, lip, inset groove, bevel shading, highlights and edge.
  void _paintFinish(
    Canvas canvas,
    Size size,
    Path path,
    double lip, {
    required bool tint,
  }) {
    final w = size.width, h = size.height;
    final shine = _shine;
    canvas.save();
    canvas.clipPath(path);

    if (tint) canvas.drawPath(path, Paint()..shader = _holoShader(size, 0.22));

    texture.paint(
      canvas,
      RubberTextureContext(
        sim,
        size: size,
        color: color,
        alive: alive,
        dark: glow,
        strength: tint ? 0.75 : 1.0,
      ),
    );

    if (finish == RubberFinish.matte) {
      // Matte: no lip, just a soft bevel (light top-left, shade bottom-right).
      canvas.drawPath(
        path.shift(const Offset(2, 3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = lip * 1.4
          ..color = color.rim.withValues(alpha: glow ? 0.1 : 0.3)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, lip * 0.8),
      );
    } else {
      // Thick translucent lip along the edge.
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = lip * 2
          ..color = color.rim.withValues(
            alpha: (glow ? 0.16 : 0.26) * (0.4 + 0.6 * shine),
          ),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = lip * 1.1
          ..color = color.rim.withValues(
            alpha: (glow ? 0.18 : 0.3) * (0.4 + 0.6 * shine),
          )
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            lip * (finish == RubberFinish.satin ? 0.8 : 0.35),
          ),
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
            ..color = color.deep.withValues(
              alpha: (glow ? 0.45 : 0.22) * (0.5 + 0.5 * shine),
            ),
        );
        canvas.drawPath(
          inset,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = finish == RubberFinish.satin ? 1.6 : 1.2
            ..color = color.rim.withValues(
              alpha: (glow ? 0.45 : 0.8) * (0.3 + 0.7 * shine),
            )
            ..maskFilter = finish == RubberFinish.satin
                ? const MaskFilter.blur(BlurStyle.normal, 0.8)
                : null,
        );
      }
    }

    // Inner shading on the bottom-right, so the rubber reads as thick.
    canvas.drawPath(
      path.shift(const Offset(-1.5, -2.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = finish == RubberFinish.matte ? 7 : 5
        ..color = color.deep.withValues(
          alpha: glow ? 0.35 : (finish == RubberFinish.matte ? 0.26 : 0.2),
        )
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          finish == RubberFinish.matte ? 4 : 3,
        ),
    );

    if (shine > 0) _paintStreaks(canvas, size, lip, shine);
    canvas.restore();

    // Outer edge: bright and glossy, soft for satin, a quiet line for matte.
    if (finish == RubberFinish.matte) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = color.deep.withValues(alpha: glow ? 0.35 : 0.18),
      );
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w, h),
            [
              _white.withValues(alpha: (glow ? 0.75 : 0.95) * shine),
              color.rim.withValues(alpha: 0.65 * shine),
              color.rim.withValues(alpha: (glow ? 0.25 : 0.4) * shine),
            ],
            [0.0, 0.5, 1.0],
          ),
      );
    }
  }

  Shader _holoShader(Size size, double alpha) {
    final w = size.width, h = size.height;
    final t = alive ? sim.time : 0.0;
    final tilt = sim.tilt;
    final angle =
        0.72 + tilt.dx * 0.35 + (alive ? math.sin(t * 0.35) * 0.1 : 0);
    final dir = Offset(math.cos(angle), math.sin(angle));
    final span = (w + h) * 0.3 + 12;
    final shift = (alive ? t * 0.05 : 0) + tilt.dy * 0.18 + tilt.dx * 0.1;
    final center = Offset(w / 2, h / 2) + dir * (span * 2 * shift);
    final colors = [
      for (final c in color.colors) c.withValues(alpha: c.a * alpha),
    ];
    final stops = [
      for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
    ];
    return ui.Gradient.linear(
      center - dir * span,
      center + dir * span,
      colors,
      stops,
      TileMode.mirror,
    );
  }

  /// Long white reflections that hug the left and top edges (they follow
  /// the wobble because they are built from the deformed outline).
  void _paintStreaks(Canvas canvas, Size size, double lip, double shine) {
    final w = size.width, h = size.height;
    final satin = finish == RubberFinish.satin;
    final inset = lip * (satin ? 0.9 : 0.55) + 1.2;
    final leftEnd = math.min(w * 0.5, w * 0.1 + 240);
    final widthScale = satin ? 2.4 : 1.0;
    final blur = satin ? 3.0 : 0.9;

    final left = _edgeRun(
      inset,
      (x, y, nx, ny) => nx < -0.55 && y > h * 0.16 && y < h * 0.74,
    );
    if (left != null) {
      canvas.drawPath(
        left.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = (lip * 0.6).clamp(1.4, 4.0) * widthScale
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur)
          ..shader = ui.Gradient.linear(
            Offset(0, left.minY),
            Offset(0, left.maxY),
            [
              _white.withValues(alpha: 0),
              _white.withValues(alpha: (glow ? 0.6 : 0.85) * shine),
              _white.withValues(alpha: (glow ? 0.5 : 0.75) * shine),
              _white.withValues(alpha: 0),
            ],
            [0.0, 0.25, 0.65, 1.0],
          ),
      );
    }

    final top = _edgeRun(
      inset,
      (x, y, nx, ny) => ny < -0.6 && x > w * 0.1 && x < leftEnd,
    );
    if (top != null) {
      canvas.drawPath(
        top.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = (lip * 0.45).clamp(1.2, 3.2) * widthScale
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur * 0.9)
          ..shader = ui.Gradient.linear(
            Offset(top.minX, 0),
            Offset(top.maxX, 0),
            [
              _white.withValues(alpha: 0),
              _white.withValues(alpha: (glow ? 0.5 : 0.7) * shine),
              _white.withValues(alpha: 0),
            ],
            [0.0, 0.3, 1.0],
          ),
      );
    }
  }

  _Run? _edgeRun(
    double inset,
    bool Function(double x, double y, double nx, double ny) include,
  ) {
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
    var minX = double.infinity,
        maxX = -double.infinity,
        minY = double.infinity,
        maxY = -double.infinity;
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
    if (finish == RubberFinish.matte) return;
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
    if (finish == RubberFinish.satin) {
      // Satin: a soft diffuse hotspot, no sharp star.
      canvas.drawCircle(
        c,
        r * 1.3,
        Paint()
          ..color = _white.withValues(alpha: 0.35 * pulse)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r),
      );
      return;
    }
    canvas.drawCircle(
      c,
      r * 0.9,
      Paint()
        ..color = _white.withValues(alpha: 0.5 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.6),
    );
    canvas.drawPath(
      RubberGlitterTexture.starPath(c, r * 1.25 * pulse),
      Paint()..color = _white.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(RubberPainter old) =>
      old.sim != sim ||
      old.color != color ||
      old.layer != layer ||
      old.texture != texture ||
      old.finish != finish ||
      old.glow != glow ||
      old.elevation != elevation ||
      old.alive != alive ||
      old.overlay != overlay ||
      old.focus != focus ||
      old.focusColor != focusColor ||
      old.ringColor != ringColor ||
      old.ringWidth != ringWidth ||
      old.inset != inset ||
      old.surfaceOpacity != surfaceOpacity;
}

class _Run {
  _Run(this.path, this.minX, this.maxX, this.minY, this.maxY);
  final Path path;
  final double minX, maxX, minY, maxY;
}

/// Clips content to the current deformed outline.
class RubberClipper extends CustomClipper<Path> {
  RubberClipper(this.sim) : super(reclip: sim);
  final RubberSim sim;

  @override
  Path getClip(Size size) {
    if (sim.size != size) {
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(sim.radius),
        ),
      );
    }
    return sim.outline;
  }

  @override
  bool shouldReclip(RubberClipper oldClipper) => oldClipper.sim != sim;
}
