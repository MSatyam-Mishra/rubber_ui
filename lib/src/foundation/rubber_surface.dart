import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'rubber_color.dart';
import 'rubber_physics.dart';
import 'rubber_skin.dart';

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
    this.pixelRatio = 1,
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

  /// Device pixels per logical pixel, for textures that draw images.
  final double pixelRatio;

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
    final batch = RubberSpriteBatch.begin(
      canvas,
      pixelRatio: ctx.pixelRatio,
      capacity: g.dotCount + g.starCount * 2,
    );
    int glitter(double alpha) =>
        ctx.color.glitter.withValues(alpha: alpha * ctx.strength).toARGB32();
    final dim = glitter(0.16), lit = glitter(0.42), bright = glitter(0.85);
    final dots = g.dots;
    for (var i = 0; i < g.dotCount; i++) {
      final o = i * 5;
      final tw = 0.5 + 0.5 * math.sin(t * dots[o + 4] + dots[o + 3]);
      batch.dot(
        dots[o] * w + pdx,
        dots[o + 1] * h + pdy,
        dots[o + 2],
        tw < 0.45 ? dim : (tw < 0.85 ? lit : bright),
      );
    }
    if (stars) {
      final st = g.stars;
      for (var i = 0; i < g.starCount; i++) {
        final o = i * 6;
        final raw = ctx.alive
            ? 0.5 + 0.5 * math.sin(t * st[o + 4] + st[o + 3])
            : 0.7;
        final tw = raw * raw * raw;
        final r = st[o + 2] * (0.45 + 0.75 * tw);
        final a = 0.3 + 0.7 * tw;
        final x = st[o] * w + tilt.dx * 3, y = st[o + 1] * h + tilt.dy * 3;
        final tint = Color.lerp(
          ctx.color.colors.first,
          ctx.color.colors.last,
          st[o + 5],
        )!;
        final halo = Color.lerp(
          tint,
          _white,
          0.3,
        )!.withValues(alpha: 0.55 * a * ctx.strength);
        batch
          ..halo(x, y, r, halo.toARGB32())
          ..star(x, y, r, glitter(a));
      }
    }
    batch.end();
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
      dots[o + 2] = r.nextDouble() < 0.25 ? 1 : 0.6; // radius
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
  }

  late final Float32List dots;
  late final Float32List stars;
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
    final px = ctx.tilt.dx * 2.5, py = ctx.tilt.dy * 2.5;
    final palette = [
      for (final c in colors)
        c.withValues(alpha: 0.9 * ctx.strength).toARGB32(),
    ];
    final batch = RubberSpriteBatch.begin(
      canvas,
      pixelRatio: ctx.pixelRatio,
      capacity: s.length ~/ 5,
    );
    for (var o = 0; o < s.length; o += 5) {
      batch.capsule(
        s[o] * w + px,
        s[o + 1] * h + py,
        1.3 * scale,
        s[o + 3] * scale / 2,
        s[o + 2] + (ctx.alive ? math.sin(ctx.time * 0.7 + o) * 0.12 : 0),
        palette[s[o + 4].toInt()],
      );
    }
    batch.end();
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
    final argb = (color ?? ctx.color.rim)
        .withValues(alpha: (ctx.darkRubber ? 0.2 : 0.5) * ctx.strength)
        .toARGB32();
    final batch = RubberSpriteBatch.begin(
      canvas,
      pixelRatio: ctx.pixelRatio,
      capacity: ((h / row).ceil() + 4) * ((w / spacing).ceil() + 4),
    );
    var ri = 0;
    for (var y = -row + (shift * 0.866) % row; y < h + row; y += row, ri++) {
      final xo = (ri.isOdd ? spacing / 2 : 0) + shift % spacing - spacing;
      for (var x = xo; x < w + spacing; x += spacing) {
        batch.dot(x + ctx.tilt.dx * 2, y + ctx.tilt.dy * 2, radius, argb);
      }
    }
    batch.end();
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
    // One soft ribbon mesh for all the veins: the blur is in the vertex
    // colors, which is far cheaper than blurring lines.
    if (veins <= 0) return;
    final columns = math.min(
      (w / 6).ceil() + 5,
      65535 ~/ (veins * 2 * _RibbonMesh.rows),
    );
    final step = (w + 24) / (columns - 1);
    final mesh = _RibbonMesh(veins * 2, columns);
    final light = _white.withValues(
      alpha: (ctx.darkRubber ? 0.22 : 0.5) * ctx.strength,
    );
    final dark = ctx.color.deep.withValues(alpha: 0.14 * ctx.strength);
    final xs = Float32List(columns), ys = Float32List(columns);
    for (var o = 0; o < v.length; o += 6) {
      for (var i = 0; i < columns; i++) {
        final x = i * step - 12;
        final u = x / w * math.pi * 2 * v[o + 2];
        xs[i] = x;
        ys[i] =
            v[o] * h +
            math.sin(u + v[o + 3] + t * v[o + 5]) * v[o + 1] * h +
            math.sin(u * 2.3 + v[o + 3] * 1.7 - t * v[o + 5] * 0.6) *
                v[o + 1] *
                h *
                0.35;
      }
      mesh
        ..add(xs, ys, 0, v[o + 4], 1.2, light)
        ..add(xs, ys, v[o + 4] * 0.9 + 0.8, 1, 0.35, dark);
    }
    mesh.draw(canvas);
  }
}

/// Soft lines, drawn together as one mesh.
class _RibbonMesh {
  _RibbonMesh(this.ribbons, this.columns)
    : _positions = Float32List(ribbons * columns * rows * 2),
      _colors = Int32List(ribbons * columns * rows),
      _indices = Uint16List(ribbons * (columns - 1) * (rows - 1) * 6);

  /// Points across a ribbon.
  static const int rows = 7;

  final int ribbons, columns;
  final Float32List _positions;
  final Int32List _colors;
  final Uint16List _indices;
  int _vertex = 0, _index = 0;

  /// A line through the points, [shift] lower, [width] wide and blurred by
  /// [sigma].
  void add(
    Float32List xs,
    Float32List ys,
    double shift,
    double width,
    double sigma,
    Color color,
  ) {
    final reach = width / 2 + sigma * 2.2;
    final offsets = Float64List(rows);
    final shades = Int32List(rows);
    // Coverage across a blurred line: a box smoothed by a (logistic) bell.
    double edge(double d) => 1 / (1 + math.exp(-1.7 * d / sigma));
    for (var r = 0; r < rows; r++) {
      final d = offsets[r] = (r / (rows - 1) * 2 - 1) * reach;
      final cover = r == 0 || r == rows - 1
          ? 0.0
          : edge(d + width / 2) - edge(d - width / 2);
      shades[r] = color.withValues(alpha: color.a * cover).toARGB32();
    }
    for (var i = 0; i < columns; i++) {
      final a = math.max(0, i - 1), b = math.min(columns - 1, i + 1);
      final dx = xs[b] - xs[a], dy = ys[b] - ys[a];
      final length = math.sqrt(dx * dx + dy * dy);
      final nx = -dy / length, ny = dx / length;
      for (var r = 0; r < rows; r++) {
        final at = _vertex + r;
        _positions[at * 2] = xs[i] + nx * offsets[r];
        _positions[at * 2 + 1] = ys[i] + shift + ny * offsets[r];
        _colors[at] = shades[r];
        if (i == columns - 1 || r == rows - 1) continue;
        _indices
          ..[_index] = at
          ..[_index + 1] = at + 1
          ..[_index + 2] = at + rows
          ..[_index + 3] = at + 1
          ..[_index + 4] = at + rows + 1
          ..[_index + 5] = at + rows;
        _index += 6;
      }
      _vertex += rows;
    }
  }

  void draw(Canvas canvas) {
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      _positions,
      colors: _colors,
      indices: _indices,
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }
}

// ------------------------------------------------------------------- grain

/// Fine speckled grain, like matte silicone.
class RubberGrainTexture extends RubberTexture {
  const RubberGrainTexture({this.density = 1});
  final double density;

  @override
  void paint(Canvas canvas, RubberTextureContext ctx) {
    final area = ctx.size.width * ctx.size.height;
    if (area <= 0 || density <= 0) return;
    // Specks per pixel, thinning out on very large surfaces.
    final specks = math.min(density / 22, 2600 / area);
    // Its own patch of the grain for every surface.
    final shift = ctx.memo(this, () {
      final r = math.Random(ctx.seed + 51);
      return Offset(r.nextDouble(), r.nextDouble()) * RubberGrain.size;
    });
    final rect = (Offset.zero & ctx.size).inflate(48);
    RubberGrain.paint(
      canvas,
      rect,
      specks: specks,
      color: _white.withValues(alpha: 0.16 * ctx.strength),
      shift: shift,
    );
    RubberGrain.paint(
      canvas,
      rect,
      specks: specks,
      color: ctx.color.deep.withValues(alpha: 0.14 * ctx.strength),
      shift: shift + const Offset(71, 37),
    );
  }
}
