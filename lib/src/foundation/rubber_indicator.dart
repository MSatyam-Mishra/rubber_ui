import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'rubber_body.dart';
import 'rubber_color.dart';
import 'rubber_layer.dart';
import 'rubber_surface.dart';
import 'rubber_theme.dart';

/// A rubber blob that slides between [RubberIndicatorTarget]s below it.
///
/// Mark the items with [RubberIndicatorTarget] and set [active] to the id of
/// the item to highlight. When [active] changes the blob travels to the new
/// item: its leading edge races ahead while the trailing edge lags, so it
/// stretches like goo, then catches up and wobbles into place. Setting
/// [active] to null shrinks it away; giving it an id again pops it back in.
///
/// Used by tabs, toggle groups, menus, navigation, the sidebar, the calendar
/// and pagination. The blob is painted behind [child] unless [foreground].
class RubberIndicator extends StatefulWidget {
  const RubberIndicator({
    super.key,
    required this.child,
    this.active,
    this.color,
    this.texture,
    this.finish,
    this.borderRadius,
    this.circle = false,
    this.inflate = EdgeInsets.zero,
    this.elevation = 1,
    this.inset = false,
    this.surfaceOpacity = 1,
    this.stiffness = 320,
    this.lag = 0.4,
    this.foreground = false,
    this.controller,
  });

  final Widget child;

  /// Id of the [RubberIndicatorTarget] to highlight, or null for none.
  final Object? active;

  /// Rubber of the blob. Defaults to the theme's primary.
  final RubberColor? color;
  final RubberTexture? texture;
  final RubberFinish? finish;
  final double? borderRadius;

  /// Capsule-shaped blob.
  final bool circle;

  /// Grows (positive) or shrinks (negative) the blob around the target.
  final EdgeInsets inflate;
  final double elevation;

  /// Draw a recessed well instead of raised rubber.
  final bool inset;

  /// Fades the blob (e.g. for subtle hover highlights).
  final double surfaceOpacity;

  /// Spring stiffness of the leading edge.
  final double stiffness;

  /// Stiffness ratio of the trailing edge (lower = longer stretch).
  final double lag;

  /// Paint the blob above [child] (it never takes pointer events).
  final bool foreground;

  /// Jiggle / splat the blob from outside.
  final RubberController? controller;

  @override
  State<RubberIndicator> createState() => _RubberIndicatorState();
}

/// Marks a widget that a [RubberIndicator] can slide to.
class RubberIndicatorTarget extends StatefulWidget {
  const RubberIndicatorTarget({
    super.key,
    required this.id,
    required this.child,
  });

  final Object id;
  final Widget child;

  @override
  State<RubberIndicatorTarget> createState() => _RubberIndicatorTargetState();
}

class _IndicatorScope extends InheritedWidget {
  const _IndicatorScope({required this.state, required super.child});

  final _RubberIndicatorState state;

  @override
  bool updateShouldNotify(_IndicatorScope oldWidget) =>
      oldWidget.state != state;
}

class _RubberIndicatorTargetState extends State<RubberIndicatorTarget> {
  _RubberIndicatorState? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context
        .dependOnInheritedWidgetOfExactType<_IndicatorScope>()
        ?.state;
    if (scope != _scope) {
      _scope?._unregister(widget.id, this);
      _scope = scope;
      _scope?._register(widget.id, this);
    }
  }

  @override
  void didUpdateWidget(RubberIndicatorTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _scope?._unregister(oldWidget.id, this);
      _scope?._register(widget.id, this);
    }
  }

  @override
  void dispose() {
    _scope?._unregister(widget.id, this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PaintReporter(
      onPaint: () => _scope?._scheduleMeasure(),
      child: widget.child,
    );
  }
}

/// Calls [onPaint] whenever the subtree paints (moves, resizes, changes).
class _PaintReporter extends SingleChildRenderObjectWidget {
  const _PaintReporter({required this.onPaint, super.child});

  final VoidCallback onPaint;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPaintReporter(onPaint);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPaintReporter renderObject,
  ) => renderObject.onPaint = onPaint;
}

class _RenderPaintReporter extends RenderProxyBox {
  _RenderPaintReporter(this.onPaint);

  VoidCallback onPaint;

  @override
  void paint(PaintingContext context, Offset offset) {
    onPaint();
    super.paint(context, offset);
  }
}

/// One edge of the blob: a damped spring towards its target coordinate.
class _Edge {
  double x = 0, v = 0, target = 0;

  void step(double dt, double k, double c) {
    final a = -k * (x - target) - c * v;
    v += a * dt;
    x += v * dt;
  }

  bool get settled => (x - target).abs() < 0.05 && v.abs() < 0.5;

  void snap(double value) {
    x = target = value;
    v = 0;
  }
}

class _RubberIndicatorState extends State<RubberIndicator>
    with SingleTickerProviderStateMixin {
  final GlobalKey _stackKey = GlobalKey();
  final Map<Object, _RubberIndicatorTargetState> _targets = {};
  final ValueNotifier<Rect> _rect = ValueNotifier(Rect.zero);
  late final Ticker _ticker = createTicker(_tick);
  final _l = _Edge(), _t = _Edge(), _r = _Edge(), _b = _Edge();
  final _presence = _Edge();
  bool _hasRect = false;
  bool _firstMeasure = true;
  bool _measureScheduled = false;
  Duration _last = Duration.zero;
  double _shownPresence = 0;

  void _register(Object id, _RubberIndicatorTargetState target) {
    _targets[id] = target;
    if (id == widget.active) _scheduleMeasure();
  }

  void _unregister(Object id, _RubberIndicatorTargetState target) {
    if (_targets[id] == target) _targets.remove(id);
  }

  @override
  void didUpdateWidget(RubberIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _scheduleMeasure();
  }

  void _scheduleMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (mounted) _measure();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  Rect? _targetRect() {
    final target = widget.active == null ? null : _targets[widget.active];
    final stack = _stackKey.currentContext?.findRenderObject();
    final box = target?.context.findRenderObject();
    if (target == null || stack is! RenderBox || box is! RenderBox) return null;
    if (!stack.attached || !box.attached || !stack.hasSize || !box.hasSize) {
      return null;
    }
    // Measure in the stack's own coordinates so ancestor transforms (a panel
    // popping open, a dialog scaling in) don't skew the result.
    final r = MatrixUtils.transformRect(
      box.getTransformTo(stack),
      Offset.zero & box.size,
    );
    final i = widget.inflate;
    return Rect.fromLTRB(
      r.left - i.left,
      r.top - i.top,
      r.right + i.right,
      r.bottom + i.bottom,
    );
  }

  void _measure() {
    final rect = _targetRect();
    final first = _firstMeasure;
    _firstMeasure = false;
    if (rect == null) {
      if (_presence.target != 0) {
        _presence.target = 0;
        _wake();
      }
      return;
    }
    if (!_hasRect || _presence.x <= 0.01) {
      // (Re)appear on the target: instantly the first time, else pop in.
      _l.snap(rect.left);
      _t.snap(rect.top);
      _r.snap(rect.right);
      _b.snap(rect.bottom);
      _hasRect = true;
      if (first) {
        _presence.snap(1);
      } else {
        _presence.target = 1;
      }
      _publish();
      _wake();
      return;
    }
    var changed = _presence.target != 1;
    _presence.target = 1;
    if (_l.target != rect.left ||
        _t.target != rect.top ||
        _r.target != rect.right ||
        _b.target != rect.bottom) {
      _l.target = rect.left;
      _t.target = rect.top;
      _r.target = rect.right;
      _b.target = rect.bottom;
      changed = true;
    }
    if (changed) _wake();
  }

  void _wake() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    if (_presence.x != _shownPresence) setState(() {});
  }

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    dt = math.min(dt, 1 / 20);
    final k = widget.stiffness;
    final steps = (dt * 240).ceil();
    final h = dt / steps;
    for (var i = 0; i < steps; i++) {
      // The edge moving outward (in travel direction) leads, the other lags.
      void edge(_Edge e, bool leading) {
        final kk = leading ? k : k * widget.lag;
        final zeta = leading ? 0.5 : 0.75;
        e.step(h, kk, 2 * math.sqrt(kk) * zeta);
      }

      edge(_l, _l.target < _l.x);
      edge(_r, _r.target > _r.x);
      edge(_t, _t.target < _t.x);
      edge(_b, _b.target > _b.x);
      _presence.step(
        h,
        420,
        2 * math.sqrt(420) * (_presence.target > 0.5 ? 0.62 : 1.0),
      );
    }
    if (_presence.target == 0 && _presence.x < 0.01) {
      _presence.snap(0);
      _hasRect = false;
    }
    _publish();
    final settled =
        _l.settled &&
        _t.settled &&
        _r.settled &&
        _b.settled &&
        _presence.settled;
    if (settled) {
      _l.snap(_l.target);
      _t.snap(_t.target);
      _r.snap(_r.target);
      _b.snap(_b.target);
      _presence.snap(_presence.target);
      _publish();
      _ticker.stop();
    }
    if ((_presence.x - _shownPresence).abs() > 0.004 ||
        (settled && _presence.x != _shownPresence)) {
      setState(() {});
    }
  }

  void _publish() {
    final p = _presence.x;
    var left = math.min(_l.x, _r.x), right = math.max(_l.x, _r.x);
    var top = math.min(_t.x, _b.x), bottom = math.max(_t.x, _b.x);
    if (p < 0.999 || p > 1.001) {
      final s = (0.45 + 0.55 * p).clamp(0.0, 1.3);
      final cx = (left + right) / 2, cy = (top + bottom) / 2;
      final hw = (right - left) / 2 * s, hh = (bottom - top) / 2 * s;
      left = cx - hw;
      right = cx + hw;
      top = cy - hh;
      bottom = cy + hh;
    }
    _rect.value = Rect.fromLTRB(left, top, right, bottom);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _rect.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _shownPresence = _presence.x;
    final visible = _hasRect && _presence.x > 0.01;
    Widget? blob;
    if (visible) {
      blob = Positioned.fill(
        child: IgnorePointer(
          child: CustomSingleChildLayout(
            delegate: _RectLayout(_rect),
            child: RubberBody(
              controller: widget.controller,
              interactive: false,
              color: widget.color ?? RubberTheme.of(context).primary,
              texture: widget.texture,
              finish: widget.finish,
              borderRadius: widget.borderRadius,
              circle: widget.circle,
              elevation: widget.elevation,
              inset: widget.inset,
              surfaceOpacity: (widget.surfaceOpacity * _presence.x).clamp(
                0.0,
                1.0,
              ),
            ),
          ),
        ),
      );
    }
    return _IndicatorScope(
      state: this,
      child: Stack(
        key: _stackKey,
        clipBehavior: Clip.none,
        children: [
          if (blob != null && !widget.foreground) blob,
          RubberContentLayer(
            child: _PaintReporter(
              onPaint: _scheduleMeasureIfActive,
              child: widget.child,
            ),
          ),
          if (blob != null && widget.foreground) blob,
        ],
      ),
    );
  }

  void _scheduleMeasureIfActive() {
    if (widget.active != null || _presence.target != 0) _scheduleMeasure();
  }
}

class _RectLayout extends SingleChildLayoutDelegate {
  _RectLayout(this.rect) : super(relayout: rect);

  final ValueNotifier<Rect> rect;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final r = rect.value;
    return BoxConstraints.tight(
      Size(math.max(0, r.width), math.max(0, r.height)),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) => rect.value.topLeft;

  @override
  bool shouldRelayout(_RectLayout oldDelegate) => oldDelegate.rect != rect;
}
