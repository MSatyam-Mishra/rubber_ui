import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// Shows how far a task has come: a rubber well with a raised rubber fill.
///
/// When [value] changes, the fill springs to its new length, overshoots and
/// settles; while it travels it thins out (stretching along its direction
/// of travel) and its leading edge trails behind and wobbles. A fill that
/// slams into the end of the track jiggles.
///
/// With [value] null the bar is indeterminate: a rubber blob shuttles back
/// and forth, its leading edge racing ahead so it stretches like goo, then
/// catching up and wobbling as it lands against each end.
class RubberProgress extends StatefulWidget {
  const RubberProgress({
    super.key,
    this.value,
    this.height = 16,
    this.color,
    this.trackColor,
    this.animateIn = true,
    this.semanticLabel,
    this.semanticsValue,
  });

  /// Progress from 0 to 1 (clamped), or null for indeterminate.
  final double? value;

  /// Height of the track. The bar fills the available width (240 px when
  /// unbounded).
  final double height;

  /// Rubber of the fill. Defaults to the theme's primary.
  final RubberColor? color;

  /// Tint of the track well. Defaults to the theme's surface.
  final RubberColor? trackColor;

  /// Spring the fill in from empty when the bar first appears.
  final bool animateIn;

  /// What the bar measures, e.g. "Upload progress".
  final String? semanticLabel;

  /// Read out instead of the default percentage, e.g. "3 of 8 files".
  final String? semanticsValue;

  @override
  State<RubberProgress> createState() => _RubberProgressState();
}

class _RubberProgressState extends State<RubberProgress>
    with TickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 170,
    damping: 12.5,
  );

  late final AnimationController _fill = AnimationController.unbounded(
    vsync: this,
  )..addListener(_fillTick);
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..addListener(_loopTick);
  final RubberController _blob = RubberController();
  bool _started = false;
  bool _forward = true;
  bool _hitWall = false;
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_started) {
      _started = true;
      _sync(initial: true);
    } else if (widget.value == null) {
      _sync();
    }
  }

  @override
  void didUpdateWidget(RubberProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      if (oldWidget.value == null) _fill.value = 0;
      _sync();
    }
  }

  void _sync({bool initial = false}) {
    final v = widget.value;
    if (v == null) {
      _fill.stop();
      if (_reduce) {
        _loop.stop();
      } else if (!_loop.isAnimating) {
        _loop.repeat();
      }
      return;
    }
    _loop.stop();
    final target = v.clamp(0.0, 1.0);
    if (_reduce || (initial && !widget.animateIn)) {
      _fill.value = target;
      return;
    }
    if (!_fill.isAnimating && (_fill.value - target).abs() < 1e-4) return;
    _fill.animateWith(
      SpringSimulation(
        _spring,
        _fill.value,
        target,
        _fill.velocity,
        snapToEnd: true,
      ),
    );
    if (!initial) _blob.jiggle(0.3);
  }

  /// Jiggle when the overshoot slams the fill into the end of the track.
  void _fillTick() {
    final v = _fill.value;
    if (v > 1.002 && !_hitWall) {
      _hitWall = true;
      _blob.jiggle(0.6);
    } else if (v < 0.99) {
      _hitWall = false;
    }
  }

  /// Wobble each time the indeterminate blob lands against an end.
  void _loopTick() {
    final forward = _loop.value < 0.5;
    if (forward != _forward) {
      _forward = forward;
      _blob.jiggle(0.5);
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    _loop.dispose();
    super.dispose();
  }

  static double _ease(double x) =>
      0.5 - 0.5 * math.cos(math.pi * x.clamp(0.0, 1.0));

  Rect _determinateRect(Size box) {
    final w = box.width, h = box.height;
    final px = _fill.value.clamp(0.0, 1.0) * w;
    if (px <= 0.01) return Rect.fromLTWH(0, h / 2, 0, 0);
    if (px < h) {
      // Too short for a capsule: a droplet that grows into one.
      final d = h * math.sqrt(px / h);
      return Rect.fromLTWH(0, (h - d) / 2, d, d);
    }
    // Thinner while moving fast: rubber stretches along its travel.
    final thin = (_fill.velocity.abs() * 0.07).clamp(0.0, 0.22);
    final fh = h * (1 - thin);
    return Rect.fromLTWH(0, (h - fh) / 2, px, fh);
  }

  Rect _indeterminateRect(Size box) {
    final w = box.width, h = box.height;
    if (_reduce) {
      final bw = w * 0.4;
      return Rect.fromLTWH((w - bw) / 2, 0, bw, h);
    }
    final t = _loop.value;
    final blob = math.min(w, math.max(h * 1.8, w * 0.26));
    final travel = math.max(0.0, w - blob);
    final forward = t < 0.5;
    final u = forward ? t * 2 : (t - 0.5) * 2;
    // The leading edge races ahead; the trailing edge lags, then catches up.
    final lead = _ease(u / 0.84);
    final trail = _ease((u - 0.16) / 0.84);
    final double left, right;
    if (forward) {
      right = blob + lead * travel;
      left = trail * travel;
    } else {
      left = travel - lead * travel;
      right = w - trail * travel;
    }
    final stretch = blob <= 0
        ? 0.0
        : ((right - left) / blob - 1).clamp(0.0, 1.0);
    final bh = h * (1 - 0.28 * stretch);
    return Rect.fromLTRB(left, (h - bh) / 2, right, (h + bh) / 2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final h = widget.height;
    final pad = (h * 0.17).clamp(2.0, 4.0);
    final v = widget.value;
    final indeterminate = v == null;

    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value:
          widget.semanticsValue ??
          (v == null ? null : '${(v.clamp(0.0, 1.0) * 100).round()}%'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.hasBoundedWidth ? constraints.maxWidth : 240.0;
          return SizedBox(
            width: w,
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: RubberBody(
                    circle: true,
                    inset: true,
                    texture: RubberTexture.none,
                    elevation: 0,
                    interactive: false,
                    color: widget.trackColor ?? theme.surface,
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.all(pad),
                    child: CustomSingleChildLayout(
                      delegate: _FillLayout(
                        indeterminate ? _loop : _fill,
                        indeterminate ? _indeterminateRect : _determinateRect,
                      ),
                      child: RubberBody(
                        controller: _blob,
                        circle: true,
                        color: widget.color ?? theme.primary,
                        elevation: 0.35,
                        interactive: false,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FillLayout extends SingleChildLayoutDelegate {
  _FillLayout(this.animation, this.rectFor) : super(relayout: animation);

  final Listenable animation;
  final Rect Function(Size box) rectFor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final r = rectFor(constraints.biggest);
    return BoxConstraints.tight(
      Size(math.max(0, r.width), math.max(0, r.height)),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      rectFor(size).topLeft;

  @override
  bool shouldRelayout(_FillLayout oldDelegate) => true;
}
