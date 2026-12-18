import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'rubber_color.dart';
import 'rubber_physics.dart';

/// How shiny the rubber is.
enum RubberFinish {
  /// Wet-look rubber: bright edge, thick glassy lip, white streaks, star glints.
  glossy,

  /// Soft sheen: diffused highlights, subtle lip, no hard reflections.
  satin,

  /// Matte silicone: no reflections at all, just soft bevel shading.
  matte,
}

/// What [RubberTexture.paint] gets to work with. The canvas is already
/// clipped to the rubber outline.
class RubberTextureContext {
  RubberTextureContext(
    this._sim, {
    required this.size,
    required this.color,
    required this.alive,
    required this.dark,
    required this.strength,
  });

  final RubberSim _sim;
  final Size size;
  final RubberColor color;

  /// Whether ambient animation is on. When false, paint a still frame.
  final bool alive;

  /// Whether the page is dark (the rubber glows).
  final bool dark;

  /// 0..1 multiplier for opacity (lower when drawn on top of an image).
  final double strength;

  /// Whether the rubber itself is dark (e.g. nebula), so light patterns
  /// should be subtler. Most presets are light pastels.
  bool get darkRubber => color.base.computeLuminance() < 0.25;

  /// Seconds since the surface appeared (0 when not [alive]).
  double get time => alive ? _sim.time : 0;

  /// Smoothed pointer position over the surface, -1..1 (for parallax).
  Offset get tilt => _sim.tilt;

  /// A per-surface random seed, stable for the surface's lifetime.
  int get seed => _sim.seed;

  /// Caches [build]'s result for this surface until its area changes a lot.
  /// Use it for random layouts so they stay put between frames.
  T memo<T extends Object>(Object key, T Function() build) =>
      _sim.memo<T>(key, build);
}

/// A pattern painted inside the rubber (behind the content).
///
/// Use a built-in ([glitter], [bubbles], [sprinkles], [polka], [stripes],
/// [marble], [grain], [none]), configure one ([RubberGlitterTexture],
/// [RubberStripesTexture], ...), stack several with [RubberTexture.layered] or
/// draw anything with [RubberTexture.custom].
abstract class RubberTexture {
  const RubberTexture();

  void paint(Canvas canvas, RubberTextureContext context);

  static const RubberTexture none = _NoTexture();
  static const RubberTexture glitter = RubberGlitterTexture();
  static const RubberTexture bubbles = RubberBubblesTexture();
  static const RubberTexture sprinkles = RubberSprinklesTexture();
  static const RubberTexture polka = RubberPolkaTexture();
  static const RubberTexture stripes = RubberStripesTexture();
  static const RubberTexture marble = RubberMarbleTexture();
  static const RubberTexture grain = RubberGrainTexture();

  /// Every built-in texture, with a display name.
  static const List<(String, RubberTexture)> builtIns = [
    ('Glitter', glitter),
    ('Bubbles', bubbles),
    ('Sprinkles', sprinkles),
    ('Polka', polka),
    ('Stripes', stripes),
    ('Marble', marble),
    ('Grain', grain),
    ('None', none),
  ];

  /// Paint your own pattern.
  factory RubberTexture.custom(
    void Function(Canvas canvas, RubberTextureContext context) painter,
  ) = _CustomTexture;

  /// Paint several textures on top of each other, first one at the bottom.
  factory RubberTexture.layered(List<RubberTexture> layers) = _LayeredTexture;
}

class _NoTexture extends RubberTexture {
  const _NoTexture();
  @override
  void paint(Canvas canvas, RubberTextureContext context) {}
}

class _CustomTexture extends RubberTexture {
  const _CustomTexture(this.painter);
  final void Function(Canvas canvas, RubberTextureContext context) painter;
  @override
  void paint(Canvas canvas, RubberTextureContext context) =>
      painter(canvas, context);
}

class _LayeredTexture extends RubberTexture {
  const _LayeredTexture(this.layers);
  final List<RubberTexture> layers;
  @override
  void paint(Canvas canvas, RubberTextureContext context) {
    for (final l in layers) {
      l.paint(canvas, context);
    }
  }
}

const Color _white = Color(0xFFFFFFFF);

// ----------------------------------------------------------------- glitter

/// Twinkling glitter dots plus four-point star sparkles with a soft halo.
class RubberGlitterTexture extends RubberTexture {
  const RubberGlitterTexture({this.density = 1, this.stars = true});

  /// Multiplier for the number of dots and stars.
  final double density;
  final bool stars;

  @override
  void paint(Canvas canvas, RubberTextureContext ctx) {
    final size = ctx.size;
    final g = ctx.memo(this, () => _GlitterLayout(ctx.seed, size, density));
    final w = size.width, h = size.height, t = ctx.time, tilt = ctx.tilt;
    final pdx = tilt.dx * 1.5, pdy = tilt.dy * 1.5;
    final counts = g.counts..fillRange(0, 6, 0);
    final dots = g.dots;
    for (var i = 0; i < g.dotCount; i++) {
      final o = i * 5;
      final tw = 0.5 + 0.5 * math.sin(t * dots[o + 4] + dots[o + 3]);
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
        ..color = ctx.color.glitter.withValues(
          alpha: levelAlpha[b ~/ 2] * ctx.strength,
        )
        ..strokeWidth = b.isOdd ? 2.0 : 1.2;
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.sublistView(g.buffers[b], 0, c * 2),
        paint,
      );
    }
    if (!stars) return;
    final st = g.stars;
    final glowPaint = Paint();
    final starPaint = Paint();
    for (var i = 0; i < g.starCount; i++) {
      final o = i * 6;
      final raw = ctx.alive
          ? 0.5 + 0.5 * math.sin(t * st[o + 4] + st[o + 3])
          : 0.7;
      final tw = raw * raw * raw;
      final r = st[o + 2] * (0.45 + 0.75 * tw);
      final a = (0.3 + 0.7 * tw) * ctx.strength;
      final c = Offset(st[o] * w + tilt.dx * 3, st[o + 1] * h + tilt.dy * 3);
      final tint = Color.lerp(
        ctx.color.colors.first,
        ctx.color.colors.last,
        st[o + 5],
      )!;
      glowPaint
        ..color = Color.lerp(tint, _white, 0.3)!.withValues(alpha: 0.55 * a)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.7);
      canvas.drawCircle(c, r * 0.9, glowPaint);
      starPaint.color = ctx.color.glitter.withValues(alpha: a);
      canvas.drawPath(starPath(c, r), starPaint);
    }
  }

  /// A concave four-point sparkle.
  static Path starPath(Offset c, double r) {
    final s = r * 0.16;
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + s, c.dy - s, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + s, c.dy + s, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - s, c.dy + s, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - s, c.dy - s, c.dx, c.dy - r)
      ..close();
  }
}

class _GlitterLayout {
  _GlitterLayout(int seed, Size size, double density) {
    final r = math.Random(seed);
    final area = size.width * size.height;
    final dotCount = (area / 160 * density).round().clamp(6, 320);
    final starCount = (area / 5200 * density).round().clamp(1, 11);
    dots = Float32List(dotCount * 5);
    for (var i = 0; i < dotCount; i++) {
      final o = i * 5;
      dots[o] = r.nextDouble();
      dots[o + 1] = r.nextDouble();
      dots[o + 2] = r.nextDouble() < 0.25 ? 1 : 0;
      dots[o + 3] = r.nextDouble() * math.pi * 2;
      dots[o + 4] = 0.8 + r.nextDouble() * 3.2;
    }
    final maxStar = (size.shortestSide * 0.16).clamp(2.5, 7.5);
    stars = Float32List(starCount * 6);
    for (var i = 0; i < starCount; i++) {
      final o = i * 6;
      stars[o] = 0.06 + r.nextDouble() * 0.88;
      stars[o + 1] = 0.1 + r.nextDouble() * 0.8;
      stars[o + 2] = maxStar * (0.45 + r.nextDouble() * 0.55);
      stars[o + 3] = r.nextDouble() * math.pi * 2;
      stars[o + 4] = 0.6 + r.nextDouble() * 1.8;
      stars[o + 5] = r.nextDouble();
    }
    buffers = List.generate(6, (_) => Float32List(dotCount * 2));
  }

  late final Float32List dots;
  late final Float32List stars;
  late final List<Float32List> buffers;
  final Int32List counts = Int32List(6);
  int get dotCount => dots.length ~/ 5;
  int get starCount => stars.length ~/ 6;
}

// ----------------------------------------------------------------- bubbles

/// Air bubbles trapped in the rubber, slowly rising and swaying.
class RubberBubblesTexture extends RubberTexture {
  const RubberBubblesTexture({this.density = 1});
  final double density;

  @override
  void paint(Canvas canvas, RubberTextureContext ctx) {
    final size = ctx.size;
    final w = size.width, h = size.height, t = ctx.time;
    final b = ctx.memo(this, () {
      final r = math.Random(ctx.seed + 11);
      final count = (w * h / 1700 * density).round().clamp(3, 40);
      final scale = (size.shortestSide / 70).clamp(0.5, 1.3);
      return Float32List.fromList([
        for (var i = 0; i < count; i++) ...[
          r.nextDouble(), // fx
          r.nextDouble(), // phase
          (1.3 + math.pow(r.nextDouble(), 2) * 5) * scale, // radius
          5 + r.nextDouble() * 11, // speed
          0.7 + r.nextDouble() * 1.4, // sway frequency
          0.8 + r.nextDouble() * 2.4, // sway amount
        ],
      ]);
    });
    final fill = Paint();
    final ring = Paint()..style = PaintingStyle.stroke;
    final shine = Paint();
    for (var o = 0; o < b.length; o += 6) {
      final rad = b[o + 2];
      final span = h + rad * 4;
      final y = h + rad * 2 - ((b[o + 1] * span + t * b[o + 3]) % span);
      final x =
          b[o] * w +
          math.sin(t * b[o + 4] + b[o + 1] * 9) * b[o + 5] +
          ctx.tilt.dx * 2;
      final fade = ((y + rad) / (h * 0.3)).clamp(0.0, 1.0) * ctx.strength;
      if (fade <= 0) continue;
      final c = Offset(x, y);
      fill.color = _white.withValues(alpha: 0.16 * fade);
      canvas.drawCircle(c, rad, fill);
      // Darker lower-right edge so bubbles read on light rubber too.
      ring
        ..strokeWidth = math.max(0.9, rad * 0.2)
        ..color = ctx.color.deep.withValues(
          alpha: (ctx.darkRubber ? 0.2 : 0.38) * fade,
        );
      canvas.drawCircle(c + Offset(rad * 0.08, rad * 0.1), rad, ring);
      ring.color = _white.withValues(
        alpha: (ctx.darkRubber ? 0.45 : 0.75) * fade,
      );
      canvas.drawCircle(c, rad, ring);
      shine.color = _white.withValues(alpha: 0.85 * fade);
      canvas.drawCircle(
        c + Offset(-rad * 0.36, -rad * 0.36),
        rad * 0.26,
        shine,
      );
    }
  }
}

// --------------------------------------------------------------- sprinkles

/// Candy sprinkles suspended in the rubber.
class RubberSprinklesTexture extends RubberTexture {
  const RubberSprinklesTexture({this.density = 1, this.colors = defaultColors});
  final double density;
  final List<Color> colors;

  static const List<Color> defaultColors = [
    Color(0xFFFF8FC8),
    Color(0xFFFFE27A),
    Color(0xFF8FE3FF),
    Color(0xFFFFFFFF),
    Color(0xFFB9A6FF),
    Color(0xFF9CF2C0),
  ];

  @override
  void paint(Canvas canvas, RubberTextureContext ctx) {
    final size = ctx.size;
    final w = size.width, h = size.height;
    final s = ctx.memo(this, () {
      final r = math.Random(ctx.seed + 23);
      final count = (w * h / 620 * density).round().clamp(4, 110);
      return Float32List.fromList([
        for (var i = 0; i < count; i++) ...[
          r.nextDouble(),
          r.nextDouble(),
          r.nextDouble() * math.pi,
          4.5 + r.nextDouble() * 4.5,
          r.nextInt(colors.length).toDouble(),
        ],
      ]);
    });
    final scale = (size.shortestSide / 60).clamp(0.6, 1.2);
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6 * scale;
    final px = ctx.tilt.dx * 2.5, py = ctx.tilt.dy * 2.5;
    for (var o = 0; o < s.length; o += 5) {
      final a =
          s[o + 2] + (ctx.alive ? math.sin(ctx.time * 0.7 + o) * 0.12 : 0);
      final half = s[o + 3] * scale / 2;
      final d = Offset(math.cos(a) * half, math.sin(a) * half);
      final c = Offset(s[o] * w + px, s[o + 1] * h + py);
      p.color = colors[s[o + 4].toInt()].withValues(alpha: 0.9 * ctx.strength);
      canvas.drawLine(c - d, c + d, p);
    }
  }
}

// ------------------------------------------------------------------- polka

/// A drifting grid of soft dots.
class RubberPolkaTexture extends RubberTexture {
  const RubberPolkaTexture({
    this.spacing = 20,
    this.radius = 3.6,
    this.color,
    this.drift = true,
  });
  final double spacing;
  final double radius;

  /// Dot color (defaults to the rubber's rim color).
  final Color? color;
  final bool drift;

  @override
  void paint(Canvas canvas, RubberTextureContext ctx) {
    final w = ctx.size.width, h = ctx.size.height;
    final row = spacing * 0.866;
    final shift = drift ? (ctx.time * 6) % (spacing * 2) : 0.0;
    final pts = <double>[];
    var ri = 0;
    for (var y = -row + (shift * 0.866) % row; y < h + row; y += row, ri++) {
      final xo = (ri.isOdd ? spacing / 2 : 0) + shift % spacing - spacing;
      for (var x = xo; x < w + spacing; x += spacing) {
        pts
          ..add(x + ctx.tilt.dx * 2)
          ..add(y + ctx.tilt.dy * 2);
      }
    }
    canvas.drawRawPoints(
      ui.PointMode.points,
      Float32List.fromList(pts),
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = radius * 2
        ..color = (color ?? ctx.color.rim).withValues(
          alpha: (ctx.darkRubber ? 0.2 : 0.5) * ctx.strength,
        ),
    );
  }
}

// ----------------------------------------------------------------- stripes

/// Diagonal candy stripes that slowly scroll, like a barber pole.
class RubberStripesTexture extends RubberTexture {
  const RubberStripesTexture({
    this.width = 9,
    this.gap = 13,
    this.angle = -0.6,
    this.color,
    this.drift = true,
  });
  final double width;
  final double gap;

  /// Stripe direction in radians.
  final double angle;
  final Color? color;
  final bool drift;

  @override
  void paint(Canvas canvas, RubberTextureContext ctx) {
    final w = ctx.size.width, h = ctx.size.height;
    final diag = math.sqrt(w * w + h * h);
    final period = width + gap;
    final offset = drift ? (ctx.time * 8) % period : 0.0;
    final p = Paint()
      ..color = (color ?? ctx.color.rim).withValues(
        alpha: (ctx.darkRubber ? 0.14 : 0.34) * ctx.strength,
      );
    canvas.save();
    canvas.translate(w / 2 + ctx.tilt.dx * 2, h / 2 + ctx.tilt.dy * 2);
    canvas.rotate(angle);
    for (
      var x = -diag / 2 - period + offset;
      x < diag / 2 + period;
      x += period
    ) {
      canvas.drawRect(Rect.fromLTWH(x, -diag / 2, width, diag), p);
    }
    canvas.restore();
  }
}

// ------------------------------------------------------------------ marble

/// Soft, slowly flowing marble veins.
class RubberMarbleTexture extends RubberTexture {
  const RubberMarbleTexture({this.veins = 5});
  final int veins;

  @override
  void paint(Canvas canvas, RubberTextureContext ctx) {
    final w = ctx.size.width, h = ctx.size.height, t = ctx.time;
    final v = ctx.memo(this, () {
      final r = math.Random(ctx.seed + 37);
      return Float32List.fromList([
        for (var i = 0; i < veins; i++) ...[
          r.nextDouble(), // base y
          0.08 + r.nextDouble() * 0.22, // amplitude
          0.5 + r.nextDouble() * 1.3, // waves across
          r.nextDouble() * math.pi * 2, // phase
          0.8 + r.nextDouble() * 2.6, // thickness
          0.2 + r.nextDouble() * 0.5, // flow speed
        ],
      ]);
    });
    final light = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
    final dark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ctx.color.deep.withValues(alpha: 0.14 * ctx.strength);
    for (var o = 0; o < v.length; o += 6) {
      final path = Path();
      for (var x = -10.0; x <= w + 10; x += 5) {
        final u = x / w * math.pi * 2 * v[o + 2];
        final y =
            v[o] * h +
            math.sin(u + v[o + 3] + t * v[o + 5]) * v[o + 1] * h +
            math.sin(u * 2.3 + v[o + 3] * 1.7 - t * v[o + 5] * 0.6) *
                v[o + 1] *
                h *
                0.35;
        if (x == -10.0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      light
        ..strokeWidth = v[o + 4]
        ..color = _white.withValues(
          alpha: (ctx.darkRubber ? 0.22 : 0.5) * ctx.strength,
        );
      canvas.drawPath(path, light);
      canvas.drawPath(path.shift(Offset(0, v[o + 4] * 0.9 + 0.8)), dark);
    }
  }
}

// ------------------------------------------------------------------- grain

/// Fine speckled grain, like matte silicone.
class RubberGrainTexture extends RubberTexture {
  const RubberGrainTexture({this.density = 1});
  final double density;

  @override
  void paint(Canvas canvas, RubberTextureContext ctx) {
    final w = ctx.size.width, h = ctx.size.height;
    final g = ctx.memo(this, () {
      final r = math.Random(ctx.seed + 51);
      final count = (w * h / 22 * density).round().clamp(30, 2600);
      return [
        Float32List.fromList([
          for (var i = 0; i < count; i++) ...[
            r.nextDouble() * w,
            r.nextDouble() * h,
          ],
        ]),
        Float32List.fromList([
          for (var i = 0; i < count; i++) ...[
            r.nextDouble() * w,
            r.nextDouble() * h,
          ],
        ]),
      ];
    });
    final p = Paint()
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    p.color = _white.withValues(alpha: 0.16 * ctx.strength);
    canvas.drawRawPoints(ui.PointMode.points, g[0], p);
    p.color = ctx.color.deep.withValues(alpha: 0.14 * ctx.strength);
    canvas.drawRawPoints(ui.PointMode.points, g[1], p);
  }
}
