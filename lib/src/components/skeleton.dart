import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_color.dart';
import '../foundation/rubber_theme.dart';

/// A loading placeholder: a rubber well pressed into the page, with a slow
/// glossy shimmer band sweeping across it and a gentle breathing wobble.
///
/// Skeletons are painted directly (no soft-body simulation), so a page can
/// show dozens of them. The shimmer is positioned in screen coordinates and
/// shares one clock, so a single band of light travels across every
/// skeleton on the page instead of each one flashing on its own.
///
/// ```dart
/// Row(children: [
///   RubberSkeleton.circle(size: 48),
///   SizedBox(width: 16),
///   Expanded(child: RubberSkeleton(height: 14)),
/// ])
/// ```
class RubberSkeleton extends StatefulWidget {
  const RubberSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
    this.circle = false,
    this.color,
    this.animate = true,
    this.semanticLabel,
  });

  /// A round placeholder (avatars, icons).
  const RubberSkeleton.circle({
    super.key,
    double size = 40,
    this.color,
    this.animate = true,
    this.semanticLabel,
  }) : width = size,
       height = size,
       borderRadius = null,
       circle = true;

  /// Null fills the available width (or 120 px when unbounded).
  final double? width;

  /// Null fills the available height (or 16 px when unbounded).
  final double? height;

  /// Corner radius. Defaults to 60% of the theme radius (capped at half the
  /// height). Ignored when [circle].
  final double? borderRadius;

  /// Fully round ends (a circle when width == height).
  final bool circle;

  /// Tint of the well. Defaults to the theme's surface.
  final RubberColor? color;

  /// Shimmer and breathe. Off when the platform asks for reduced motion.
  final bool animate;

  /// Announced by screen readers. Skeletons are hidden from them by default;
  /// label the container that holds them instead.
  final String? semanticLabel;

  @override
  State<RubberSkeleton> createState() => _RubberSkeletonState();
}

class _RubberSkeletonState extends State<RubberSkeleton>
    with SingleTickerProviderStateMixin {
  // The controller only drives repaints; the painter reads the shared frame
  // clock so that every skeleton on screen stays in sync.
  late final AnimationController _tick = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  bool get _running =>
      widget.animate &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(RubberSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (_running) {
      if (!_tick.isAnimating) _tick.repeat();
    } else if (_tick.isAnimating) {
      _tick.stop();
    }
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final view = MediaQuery.maybeSizeOf(context) ?? const Size(1200, 800);
    Widget result = RepaintBoundary(
      child: _SkeletonBox(
        width: widget.width,
        height: widget.height,
        radius: widget.circle
            ? double.infinity
            : (widget.borderRadius ?? theme.radius * 0.6),
        color: theme.resolve(widget.color ?? theme.surface),
        glow: theme.glow,
        animate: _running,
        repaint: _tick,
        viewWidth: view.width,
      ),
    );
    if (widget.semanticLabel != null) {
      result = Semantics(label: widget.semanticLabel, child: result);
    } else {
      result = ExcludeSemantics(child: result);
    }
    return result;
  }
}

class _SkeletonBox extends LeafRenderObjectWidget {
  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.radius,
    required this.color,
    required this.glow,
    required this.animate,
    required this.repaint,
    required this.viewWidth,
  });

  final double? width;
  final double? height;
  final double radius;
  final RubberColor color;
  final bool glow;
  final bool animate;
  final Listenable repaint;
  final double viewWidth;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSkeleton(
    width,
    height,
    radius,
    color,
    glow,
    animate,
    repaint,
    viewWidth,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderSkeleton renderObject) {
    renderObject
      ..width = width
      ..height = height
      ..radius = radius
      ..color = color
      ..glow = glow
      ..animate = animate
      ..repaint = repaint
      ..viewWidth = viewWidth;
  }
}

class _RenderSkeleton extends RenderBox {
  _RenderSkeleton(
    this._width,
    this._height,
    this._radius,
    this._color,
    this._glow,
    this._animate,
    this._repaint,
    this._viewWidth,
  );

  static const _breathPeriod = 3.4; // seconds per breath
  static const _sweepPeriod = 2.6; // seconds between shimmer passes
  static const _sweepPortion = 0.72; // part of the period the band is moving

  double? _width;
  set width(double? v) {
    if (v == _width) return;
    _width = v;
    markNeedsLayout();
  }

  double? _height;
  set height(double? v) {
    if (v == _height) return;
    _height = v;
    markNeedsLayout();
  }

  double _radius;
  set radius(double v) {
    if (v == _radius) return;
    _radius = v;
    markNeedsPaint();
  }

  RubberColor _color;
  set color(RubberColor v) {
    if (v == _color) return;
    _color = v;
    markNeedsPaint();
  }

  bool _glow;
  set glow(bool v) {
    if (v == _glow) return;
    _glow = v;
    markNeedsPaint();
  }

  bool _animate;
  set animate(bool v) {
    if (v == _animate) return;
    _animate = v;
    markNeedsPaint();
  }

  Listenable _repaint;
  set repaint(Listenable v) {
    if (v == _repaint) return;
    if (attached) _repaint.removeListener(markNeedsPaint);
    _repaint = v;
    if (attached) _repaint.addListener(markNeedsPaint);
  }

  double _viewWidth;
  set viewWidth(double v) {
    if (v == _viewWidth) return;
    _viewWidth = v;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _repaint.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _repaint.removeListener(markNeedsPaint);
    super.detach();
  }

  Size _preferred(BoxConstraints c) {
    final w = _width ?? (c.hasBoundedWidth ? c.maxWidth : 120.0);
    final h = _height ?? (c.hasBoundedHeight ? c.maxHeight : 16.0);
    return c.constrain(Size(w, h));
  }

  @override
  double computeMinIntrinsicWidth(double height) => _width ?? 0;
  @override
  double computeMaxIntrinsicWidth(double height) => _width ?? 0;
  @override
  double computeMinIntrinsicHeight(double width) => _height ?? 16;
  @override
  double computeMaxIntrinsicHeight(double width) => _height ?? 16;

  @override
  Size computeDryLayout(BoxConstraints constraints) => _preferred(constraints);

  @override
  void performLayout() => size = _preferred(constraints);

  @override
  bool hitTestSelf(Offset position) => false;

  /// The well's outline. While animating the straight edges bow in and out
  /// a little (and circles squash and stretch), like breathing jelly.
  Path _shape(Size size, double breath, double phase) {
    final w = size.width, h = size.height;
    final r = math.min(_radius, size.shortestSide / 2);
    if (!_animate) {
      return Path()..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r)),
      );
    }

    final round = (w - 2 * r) < 1 && (h - 2 * r) < 1;
    if (round) {
      final e = 0.035 * breath;
      return Path()..addOval(
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: w * (1 + e),
          height: h * (1 - e),
        ),
      );
    }
    final amp = math.min(1.3, h * 0.07);
    final top = amp * breath;
    final bottom = amp * math.sin(phase + 1.9);
    final side = amp * 0.8 * math.sin(phase * 1.3 + 0.7);
    final rr = Radius.circular(r);
    final p = Path()..moveTo(r, 0);
    if (w - 2 * r >= 1) {
      p.quadraticBezierTo(w / 2, -2 * top, w - r, 0);
    } else {
      p.lineTo(w - r, 0);
    }
    p.arcToPoint(Offset(w, r), radius: rr);
    if (h - 2 * r >= 1) {
      p.quadraticBezierTo(w + 2 * side, h / 2, w, h - r);
    } else {
      p.lineTo(w, h - r);
    }
    p.arcToPoint(Offset(w - r, h), radius: rr);
    if (w - 2 * r >= 1) {
      p.quadraticBezierTo(w / 2, h + 2 * bottom, r, h);
    } else {
      p.lineTo(r, h);
    }
    p.arcToPoint(Offset(0, h - r), radius: rr);
    if (h - 2 * r >= 1) {
      p.quadraticBezierTo(-2 * side, h / 2, 0, r);
    } else {
      p.lineTo(0, r);
    }
    p.arcToPoint(Offset(r, 0), radius: rr);
    return p..close();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) return;
    final canvas = context.canvas;
    final w = size.width, h = size.height;
    final color = _color;
    final glow = _glow;

    // Shared clock + screen position: one band of light for the whole page.
    final t = _animate
        ? SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds /
              1e6
        : 0.0;
    final origin = _animate ? localToGlobal(Offset.zero) : Offset.zero;
    final phase =
        2 * math.pi * t / _breathPeriod + origin.dx * 0.011 + origin.dy * 0.017;
    final breath = _animate ? math.sin(phase) : 0.0;

    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    final path = _shape(size, breath, phase);

    // Floor of the well, with a faint holographic tint. On dark pages the
    // floor is lifted a little above the page so the placeholder reads.
    final pulse = 1 + 0.18 * breath;
    canvas.drawPath(
      path,
      Paint()
        ..color = glow
            ? color.rim.withValues(alpha: 0.05 * pulse)
            : color.deep.withValues(alpha: 0.1 * pulse),
    );
    final holo = [
      for (final c in color.colors) c.withValues(alpha: glow ? 0.62 : 0.3),
    ];
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w, h), holo, [
          for (var i = 0; i < holo.length; i++) i / (holo.length - 1),
        ]),
    );

    canvas.save();
    canvas.clipPath(path);
    // Inner shadow under the top-left rim: the well is pressed in.
    canvas.drawPath(
      path.shift(const Offset(0.8, 2.2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color.deep.withValues(alpha: glow ? 0.75 : 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    if (_animate) {
      // The glossy band, slanted, travelling left to right in screen space.
      final cycle = (t % _sweepPeriod) / _sweepPeriod;
      final u = cycle / _sweepPortion;
      if (u <= 1) {
        const band = 150.0;
        final travel = _viewWidth + 2 * band + 200;
        final x = -band - 100 + _ease(u) * travel;
        final dir = Offset(1, 0.38) / Offset(1, 0.38).distance;
        // Global (x, 0) on the slanted band, converted to local coordinates.
        final center = Offset(x, 0) - origin;
        final highlight = glow
            ? color.rim.withValues(alpha: 0.2)
            : const Color(0xC7FFFFFF);
        final clear = highlight.withValues(alpha: 0);
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..shader = ui.Gradient.linear(
              center - dir * band,
              center + dir * band,
              [
                clear,
                highlight.withValues(alpha: highlight.a * 0.55),
                highlight,
                highlight.withValues(alpha: highlight.a * 0.55),
                clear,
              ],
              const [0.0, 0.38, 0.5, 0.62, 1.0],
            ),
        );
      }
    }
    canvas.restore();

    // Rim: shaded at the top, catching the light at the lower lip.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          [
            color.deep.withValues(alpha: glow ? 0.4 : 0.14),
            color.deep.withValues(alpha: 0),
            (glow ? color.rim : const Color(0xFFFFFFFF)).withValues(
              alpha: glow ? 0.2 : 0.95,
            ),
          ],
          const [0.0, 0.45, 1.0],
        ),
    );
    canvas.restore();
  }

  static double _ease(double x) =>
      0.5 - 0.5 * math.cos(math.pi * x.clamp(0.0, 1.0));
}
