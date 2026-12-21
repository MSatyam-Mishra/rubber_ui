import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'rubber_color.dart';
import 'rubber_physics.dart';
import 'rubber_skin.dart';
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
///
/// The shadow, lip, groove and reflections are expensive to draw, so they are
/// drawn once into an image that then bends with the simulation. Only the
/// gradient, the texture and the glints are drawn anew on every frame.
class RubberPainter extends CustomPainter implements RubberSkinArtist {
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
    this.glintsBehind = false,
    this.pixelRatio,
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

  /// Draw the glints with the back layer. Saves a layer on surfaces whose
  /// content never covers the top-left corner.
  final bool glintsBehind;

  /// Device pixels per logical pixel. Defaults to that of the main view.
  final double? pixelRatio;

  static const _white = Color(0xFFFFFFFF);
  static const _clear = Color(0x00FFFFFF);

  /// How strong reflections are for this finish (glossy 1, satin ~0.45, matte 0).
  double get _shine => switch (finish) {
    RubberFinish.glossy => 1.0,
    RubberFinish.satin => 0.45,
    RubberFinish.matte => 0.0,
  };

  late final double _ratio =
      pixelRatio ??
      ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ??
      1;

  /// What the baked part of this surface depends on.
  late final RubberSkinStyle _style = RubberSkinStyle(
    color: color,
    finish: finish,
    glow: glow,
    elevation: inset ? 0 : elevation.clamp(0.0, 3.0),
    inset: inset,
    focusColor: focus ? focusColor : null,
    ringColor: ringWidth > 0 ? ringColor : null,
    ringWidth: ringColor == null ? 0 : ringWidth,
    // Finer than the screen where that is coarse: the image rarely lines up
    // with the pixels, and this keeps thin lines crisp.
    scale: _ratio.clamp(2.0, 2.5),
  );

  /// Whether the front layer draws the finish. The content of a well lies on
  /// its floor, so there the finish always stays behind it.
  bool get _finishInFront => overlay && !inset;

  bool get _hasGlints => !inset && finish != RubberFinish.matte;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || sim.size != size) return;
    if (surfaceOpacity <= 0.002) return;
    final front = layer == RubberLayer.front;
    final finishHere = front == _finishInFront;
    final glintsHere = _hasGlints && front == (_finishInFront || !glintsBehind);
    if (front && !finishHere && !glintsHere) return;
    final fade = surfaceOpacity < 0.998;
    if (fade) {
      canvas.saveLayer(
        (Offset.zero & size).inflate(48),
        Paint()..color = Color.fromRGBO(0, 0, 0, surfaceOpacity),
      );
    }
    if (!front || finishHere) {
      final skin = RubberSkins.resolve(sim, _style, this);
      if (!front) {
        if (skin == null) {
          paintUnder(canvas, sim);
        } else {
          skin.paintUnder(canvas, sim);
          _fillMiddle(canvas, skin.middle);
        }
        _paintBody(canvas, size, skin != null);
      }
      if (finishHere) {
        _paintTexture(canvas, size, skin != null);
        if (skin == null) {
          paintOver(canvas, sim);
        } else {
          skin.paintOver(canvas, sim);
        }
      }
    }
    if (glintsHere) _paintGlints(canvas, size);
    if (fade) canvas.restore();
  }

  // ------------------------------------------------------------------ body

  // While the outline is practically at rest, a plain rounded rectangle is
  // all it takes. The mesh on top still moves with the real outline.

  void _fill(Canvas canvas, Paint paint, bool calm) => calm
      ? canvas.drawRRect(sim.restShape, paint)
      : canvas.drawPath(sim.outline, paint);

  // Gradients that only depend on the size.
  Size? _shadedFor;
  late Paint _depth, _light;

  void _shade(Size size) {
    if (size == _shadedFor) return;
    _shadedFor = size;
    final w = size.width, h = size.height;
    // Depth: darker towards the bottom.
    _depth = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, h),
        [_clear, color.deep.withValues(alpha: glow ? 0.28 : 0.16)],
        [0.4, 1.0],
      );
    // Soft inner light, as if light scatters inside the rubber.
    final inner = switch (finish) {
      RubberFinish.glossy => glow ? 0.10 : 0.22,
      RubberFinish.satin => glow ? 0.12 : 0.26,
      RubberFinish.matte => glow ? 0.05 : 0.12,
    };
    _light = Paint()
      ..shader = ui.Gradient.radial(
        Offset(w * 0.42, h * 0.38),
        math.max(w, h) * 0.75,
        [color.rim.withValues(alpha: inner), color.rim.withValues(alpha: 0)],
      );
  }

  /// The gradient and light inside the rubber, or the floor of a well.
  void _paintBody(Canvas canvas, Size size, bool skinned) {
    final calm = skinned && sim.isCalm;
    if (inset) {
      // On dark pages the floor is lifted slightly so the recess reads
      // against the page.
      _fill(
        canvas,
        Paint()
          ..color = glow
              ? color.rim.withValues(alpha: 0.07)
              : color.deep.withValues(alpha: 0.075),
        calm,
      );
      _fill(
        canvas,
        Paint()..shader = _holoShader(size, glow ? 0.3 : 0.2),
        calm,
      );
      return;
    }
    // Matte rubber is fully opaque.
    final opacity = finish == RubberFinish.matte ? 1.0 : color.opacity;
    _fill(canvas, Paint()..shader = _holoShader(size, opacity), calm);
    _shade(size);
    _fill(canvas, _depth, calm);
    _fill(canvas, _light, calm);
  }

  void _paintTexture(Canvas canvas, Size size, bool skinned) {
    final calm = skinned && sim.isCalm;
    // Rubber over an image: let the image through, tinted.
    if (_finishInFront) {
      _fill(canvas, Paint()..shader = _holoShader(size, 0.22), calm);
    }
    if (identical(texture, RubberTexture.none)) return;
    canvas.save();
    if (calm) {
      canvas.clipRRect(sim.restShape);
    } else {
      canvas.clipPath(sim.outline);
    }
    texture.paint(
      canvas,
      RubberTextureContext(
        sim,
        size: size,
        color: color,
        alive: alive,
        dark: glow,
        strength: inset ? 0.5 : (overlay ? 0.75 : 1.0),
        pixelRatio: _ratio,
      ),
    );
    canvas.restore();
  }

  // ----------------------------------------------------------- baked parts

  @override
  bool get hasUnder => !inset || focus || (ringColor != null && ringWidth > 0);

  @override
  void paintUnder(Canvas canvas, RubberSim s) {
    final path = s.outline;
    if (inset) return _paintRings(canvas, path);

    // Drop shadow (light) or neon glow (dark).
    if (elevation > 0) {
      final e = elevation.clamp(0.0, 3.0);
      if (glow) {
        canvas.drawPath(
          path,
          Paint()
            ..color = _glowColor
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 + 6 * e),
        );
      }
      canvas.drawPath(
        path.shift(Offset(0, 2 + 3 * e)),
        Paint()
          ..color = _shadowColor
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
  }

  Color get _glowColor => color.colors.first.withValues(
    alpha:
        (finish == RubberFinish.matte ? 0.16 : 0.28) * math.min(1.0, elevation),
  );

  Color get _shadowColor => color.deep.withValues(
    alpha: (glow ? 0.5 : 0.26) * math.min(1.0, elevation),
  );

  /// The shadow under the middle of a large surface, which the skin leaves
  /// out. It shows a little, because rubber is translucent.
  void _fillMiddle(Canvas canvas, RRect? middle) {
    if (middle == null || inset || elevation <= 0) return;
    if (finish == RubberFinish.matte || color.opacity >= 1) return;
    final paint = Paint()..isAntiAlias = false;
    if (glow) canvas.drawRRect(middle, paint..color = _glowColor);
    canvas.drawRRect(middle, paint..color = _shadowColor);
  }

  @override
  void paintOver(Canvas canvas, RubberSim s) =>
      inset ? _paintRecess(canvas, s) : _paintFinish(canvas, s);

  /// A recessed channel pressed into the page: inner shadow under the
  /// top-left edge and light catching the lower lip.
  void _paintRecess(Canvas canvas, RubberSim s) {
    final path = s.outline, size = s.size;
    canvas.save();
    canvas.clipPath(path);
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
          Offset(0, size.height),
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

  /// Lip, inset groove, bevel shading, highlights and edge.
  void _paintFinish(Canvas canvas, RubberSim s) {
    final path = s.outline, size = s.size, lip = rubberLip(size);
    final w = size.width, h = size.height;
    final shine = _shine;
    canvas.save();
    canvas.clipPath(path);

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

    if (shine > 0) _paintStreaks(canvas, s, lip, shine);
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

  /// Long white reflections that hug the left and top edges.
  void _paintStreaks(Canvas canvas, RubberSim s, double lip, double shine) {
    final w = s.size.width, h = s.size.height;
    final satin = finish == RubberFinish.satin;
    final inset = lip * (satin ? 0.9 : 0.55) + 1.2;
    final leftEnd = math.min(w * 0.5, w * 0.1 + 240);
    final widthScale = satin ? 2.4 : 1.0;
    final blur = satin ? 3.0 : 0.9;

    final left = _edgeRun(
      s,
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
      s,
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
    RubberSim s,
    double inset,
    bool Function(double x, double y, double nx, double ny) include,
  ) {
    final m = s.sampleCount;
    if (m == 0) return null;
    var bestStart = -1, bestLen = 0, start = -1;
    for (var j = 0; j <= m; j++) {
      var ok = false;
      if (j < m) {
        final p = s.samplePoint(j);
        final n = s.sampleNormal(j);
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
      final p = s.samplePoint(j);
      final n = s.sampleNormal(j);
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

  void _paintGlints(Canvas canvas, Size size) {
    if (sim.sampleCount == 0) return;
    final p = sim.deformedSample(sim.glintSample);
    final n = sim.sampleNormal(sim.glintSample);
    final r = (size.shortestSide * 0.085).clamp(2.5, 5.0);
    final c = p - n * (rubberLip(size) * 0.7 + r * 0.6);
    final pulse = alive ? 0.85 + 0.15 * math.sin(sim.time * 1.7) : 1.0;
    int white(double alpha) => _white.withValues(alpha: alpha).toARGB32();
    final batch = RubberSpriteBatch.begin(
      canvas,
      pixelRatio: _ratio,
      capacity: 2,
    );
    if (finish == RubberFinish.satin) {
      // Satin: a soft diffuse hotspot, no sharp star.
      batch.halo(c.dx, c.dy, r * 1.44, white(0.35 * pulse));
    } else {
      batch
        ..halo(c.dx, c.dy, r, white(0.5 * pulse))
        ..star(c.dx, c.dy, r * 1.25 * pulse, white(0.95));
    }
    batch.end();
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
      old.surfaceOpacity != surfaceOpacity ||
      old.glintsBehind != glintsBehind ||
      old.pixelRatio != pixelRatio;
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

  Path? _rest;
  RRect? _restShape;

  @override
  Path getClip(Size size) {
    if (sim.size == size && !sim.isCalm) return sim.outline;
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(sim.radius),
    );
    if (shape != _restShape) {
      _restShape = shape;
      _rest = Path()..addRRect(shape);
    }
    return _rest!;
  }

  @override
  bool shouldReclip(RubberClipper oldClipper) => oldClipper.sim != sim;
}
