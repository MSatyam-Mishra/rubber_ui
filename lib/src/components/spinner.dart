import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_color.dart';
import '../foundation/rubber_theme.dart';

/// How a [RubberSpinner] moves.
enum RubberSpinnerStyle {
  /// A rubber band that spins and stretches, thinning as it stretches.
  ring,

  /// Three rubber balls that bounce and squash when they land.
  dots,
}

/// An indicator that shows something is loading.
class RubberSpinner extends StatefulWidget {
  const RubberSpinner({
    super.key,
    this.size = 20,
    this.color,
    this.style = RubberSpinnerStyle.ring,
    this.strokeWidth,
    this.semanticLabel = 'Loading',
  });

  final double size;

  /// Rubber color. Defaults to the theme's primary.
  final RubberColor? color;
  final RubberSpinnerStyle style;

  /// Band thickness of the ring style. Defaults to 17% of [size].
  final double? strokeWidth;
  final String? semanticLabel;

  @override
  State<RubberSpinner> createState() => _RubberSpinnerState();
}

class _RubberSpinnerState extends State<RubberSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _c
        ..stop()
        ..value = 0.3;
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
    final theme = RubberTheme.of(context);
    final color = theme.resolve(widget.color ?? theme.primary);
    final size = widget.style == RubberSpinnerStyle.dots
        ? Size(widget.size * 2.2, widget.size)
        : Size.square(widget.size);
    return Semantics(
      label: widget.semanticLabel,
      child: RepaintBoundary(
        child: CustomPaint(
          size: size,
          painter: widget.style == RubberSpinnerStyle.ring
              ? _RingPainter(
                  _c,
                  color,
                  widget.strokeWidth ?? widget.size * 0.17,
                  theme.glow,
                )
              : _DotsPainter(_c, color, theme.glow),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.anim, this.color, this.stroke, this.glow)
    : super(repaint: anim);

  final Animation<double> anim;
  final RubberColor color;
  final double stroke;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final c = size.center(Offset.zero);
    final stretch = 0.5 - 0.5 * math.cos(2 * math.pi * t);
    // Thinner when stretched, like a rubber band.
    final sw = stroke * (1.18 - 0.38 * stretch);
    final r = (size.shortestSide - stroke) / 2;
    final sweep = math.pi * (0.3 + 1.15 * stretch);
    final start = 2 * math.pi * t * 1.5 - sweep / 2;
    final rect = Rect.fromCircle(center: c, radius: r);

    // Faint groove the band runs in.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 0.9
        ..color = color.deep.withValues(alpha: glow ? 0.35 : 0.1),
    );
    // Soft shadow.
    canvas.drawArc(
      rect.shift(Offset(0, sw * 0.35)),
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = sw
        ..color = color.deep.withValues(alpha: glow ? 0.5 : 0.25)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sw * 0.4),
    );
    // The band, with the holographic gradient sweeping around it.
    final colors = [...color.colors, color.colors.first];
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = sw
        ..shader = ui.Gradient.sweep(
          c,
          colors,
          [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)],
          TileMode.clamp,
          0,
          2 * math.pi,
          (Matrix4.rotationZ(start)..setTranslationRaw(
                c.dx - (math.cos(start) * c.dx - math.sin(start) * c.dy),
                c.dy - (math.sin(start) * c.dx + math.cos(start) * c.dy),
                0,
              ))
              .storage,
        ),
    );
    // Glossy highlight along the outer side of the band.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r + sw * 0.18),
      start + sweep * 0.12,
      sweep * 0.55,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = sw * 0.28
        ..color = const Color(0xFFFFFFFF).withValues(alpha: glow ? 0.55 : 0.75),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.stroke != stroke || old.glow != glow;
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.anim, this.color, this.glow) : super(repaint: anim);

  final Animation<double> anim;
  final RubberColor color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height * 0.2;
    final floor = size.height - r * 0.9;
    final amp = size.height - r * 2.2;
    for (var i = 0; i < 3; i++) {
      final phase = (anim.value - i * 0.14) % 1.0;
      final hop = math.sin(math.pi * phase).abs();
      final y = floor - hop * amp;
      // Squash on the ground, stretch in the air.
      final ground = (1 - hop / 0.18).clamp(0.0, 1.0);
      final sx = 1 + 0.32 * ground - 0.08 * hop;
      final sy = 1 - 0.3 * ground + 0.1 * hop;
      final cx = size.width * (0.2 + 0.3 * i);
      final center = Offset(cx, y - r * (sy - 1));
      final oval = Rect.fromCenter(
        center: center,
        width: 2 * r * sx,
        height: 2 * r * sy,
      );
      final base = color.colors[i % color.colors.length];
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, floor + r * 0.85),
          width: 2 * r * (0.6 + 0.6 * (1 - hop)),
          height: r * 0.45,
        ),
        Paint()
          ..color = color.deep.withValues(
            alpha: (glow ? 0.45 : 0.2) * (1 - hop * 0.7),
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.3),
      );
      canvas.drawOval(
        oval,
        Paint()
          ..shader = ui.Gradient.radial(
            oval.center + Offset(-r * 0.35, -r * 0.4),
            r * 1.6,
            [color.rim, base, color.deep.withValues(alpha: 0.9)],
            [0.0, 0.55, 1.0],
          ),
      );
      canvas.drawCircle(
        oval.center + Offset(-r * 0.35 * sx, -r * 0.38 * sy),
        r * 0.24,
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      old.color != color || old.glow != glow;
}
