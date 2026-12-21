import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// Size of a [RubberSwitch].
enum RubberSwitchSize { sm, md, lg }

/// A rubber on/off switch.
///
/// The track is a pill-shaped well pressed into the page; when the switch
/// turns on it fills with [color] rubber behind the thumb. The thumb is a
/// raised rubber ball that slides over on a spring: it stretches along its
/// travel while it moves and squashes flat against the end when it lands.
/// Drag the ball to flick it (pull it past the end and it flattens), tap the
/// switch or its [label], or press Enter / Space.
class RubberSwitch extends StatefulWidget {
  const RubberSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.labelBefore = false,
    this.expand = false,
    this.size = RubberSwitchSize.md,
    this.color,
    this.thumbColor,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  });

  final bool value;

  /// Null disables the switch.
  final ValueChanged<bool>? onChanged;

  /// Text next to the switch; tapping it toggles too.
  final Widget? label;

  /// Muted helper text under the label.
  final Widget? description;

  /// Put the label before (to the left of) the switch.
  final bool labelBefore;

  /// Fill the available width, pushing label and switch apart (settings rows).
  final bool expand;
  final RubberSwitchSize size;

  /// Rubber that fills the track when on. Defaults to the theme's primary.
  final RubberColor? color;

  /// Rubber of the ball. Defaults to frosted white rubber.
  final RubberColor? thumbColor;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  @override
  State<RubberSwitch> createState() => _RubberSwitchState();
}

/// A damped spring along one axis.
class _Spring {
  _Spring(this.x) : target = x;

  double x;
  double target;
  double v = 0;

  void step(double dt, double k, double zeta) {
    final a = -k * (x - target) - 2 * math.sqrt(k) * zeta * v;
    v += a * dt;
    x += v * dt;
  }

  bool settled([double eps = 1e-3]) =>
      (x - target).abs() < eps && v.abs() < eps * 10;

  void snap([double? value]) {
    x = target = value ?? target;
    v = 0;
  }
}

class _RubberSwitchState extends State<RubberSwitch>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final _Spring _pos = _Spring(widget.value ? 1 : 0);
  final _Spring _press = _Spring(0);
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  final RubberController _thumb = RubberController();
  final RubberController _track = RubberController();
  Duration _last = Duration.zero;
  bool _dragging = false;
  double _dragFrom = 0;
  double _dragDx = 0;
  bool _wasOver = false;
  bool _focused = false;
  bool _hovered = false;

  bool get _enabled => widget.onChanged != null;
  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  ({double w, double h, double d}) get _m => switch (widget.size) {
    RubberSwitchSize.sm => (w: 36.0, h: 20.0, d: 14.0),
    RubberSwitchSize.md => (w: 46.0, h: 26.0, d: 20.0),
    RubberSwitchSize.lg => (w: 58.0, h: 32.0, d: 26.0),
  };

  @override
  void didUpdateWidget(RubberSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _thumb.jiggle(0.45);
      _seek();
    }
    if (!_enabled && _dragging) {
      _dragging = false;
      _press.target = 0;
      _seek();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  /// Sends the ball towards the end that matches [RubberSwitch.value].
  void _seek() {
    if (_dragging) return;
    _pos.target = widget.value ? 1 : 0;
    if (_reduceMotion) {
      _pos.snap();
      _press.snap();
      _frame.value++;
      return;
    }
    _wake();
  }

  void _wake() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    dt = math.min(dt, 1 / 30);
    final steps = (dt * 240).ceil();
    final h = dt / steps;
    for (var i = 0; i < steps; i++) {
      // A stiff follow while dragging, a bouncy flight when released.
      _pos.step(h, _dragging ? 1800 : 420, _dragging ? 0.85 : 0.42);
      _press.step(h, 520, 0.4);
    }
    // The ball smacks into the end of the track: the well wobbles too.
    final over = _pos.x > 1.03 || _pos.x < -0.03;
    if (over && !_wasOver && !_dragging) _track.jiggle(0.3);
    _wasOver = over;
    _frame.value++;
    if (!_dragging && _pos.settled() && _press.settled()) {
      _pos.snap();
      _press.snap();
      _frame.value++;
      _ticker.stop();
    }
  }

  void _toggle() {
    if (!_enabled) return;
    widget.onChanged!(!widget.value);
  }

  void _pressDown() {
    if (!_enabled) return;
    _press.target = 1;
    if (_reduceMotion) return;
    _wake();
  }

  void _pressUp() {
    if (_dragging) return;
    _press.target = 0;
    if (_reduceMotion) {
      _press.snap();
      return;
    }
    _wake();
  }

  void _dragStart(DragStartDetails details) {
    if (!_enabled) return;
    _dragging = true;
    _dragFrom = _pos.x.clamp(0.0, 1.0);
    _dragDx = 0;
    _press.target = 1;
    _wake();
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    final m = _m;
    _dragDx += details.delta.dx;
    var p = _dragFrom + _dragDx / (m.w - m.h);
    // Rubber resistance past the ends: the ball flattens against the wall.
    if (p > 1) {
      p = 1 + (p - 1) * 0.3;
    } else if (p < 0) {
      p *= 0.3;
    }
    _pos.target = p;
    if (_reduceMotion) _pos.snap();
    _wake();
  }

  void _dragEnd(DragEndDetails details) {
    if (!_dragging) return;
    _dragging = false;
    _press.target = 0;
    // A flick decides by its direction, a slow drag by where the finger is.
    final vx = details.primaryVelocity ?? 0;
    final next = vx.abs() > 280 ? vx > 0 : _pos.target > 0.5;
    _pos.target = next ? 1 : 0;
    _wake();
    if (next != widget.value && _enabled) {
      widget.onChanged!(next);
      // If the parent keeps the old value, the ball rolls back.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _seek();
      });
    } else {
      _seek();
    }
  }

  /// Where the ball is drawn: its centre and how much it is stretched.
  ({double cx, double sx, double sy}) _geometry(
    double pad,
    double travel,
    double d,
    double trackWidth,
  ) {
    final p = _pos.x;
    final rest = p.clamp(0.0, 1.0);
    final over = (p - rest) * travel;
    final squash = (over.abs() / d * 1.3).clamp(0.0, 0.42);
    final stretch = (_pos.v.abs() * travel / 700).clamp(0.0, 0.3);
    final press = _press.x.clamp(-0.3, 1.4);
    final w = d * (1 + stretch + 0.22 * press) * (1 - squash);
    final h = d * (1 - 0.4 * stretch) * (1 + 0.5 * squash) * (1 - 0.05 * press);
    final base = pad + rest * travel + d / 2;
    double cx;
    if (over > 0.01) {
      cx = base + d / 2 - w / 2;
    } else if (over < -0.01) {
      cx = base - d / 2 + w / 2;
    } else if (press.abs() > 0.01) {
      // A pressed ball widens towards the middle of the track.
      cx = rest > 0.5 ? base + d / 2 - w / 2 : base - d / 2 + w / 2;
    } else {
      cx = base;
    }
    final lo = pad + w / 2, hi = trackWidth - pad - w / 2;
    if (lo <= hi) cx = cx.clamp(lo, hi);
    return (cx: cx, sx: w / d, sy: h / d);
  }

  Widget _buildSwitch(RubberThemeData theme) {
    final m = _m;
    final pad = (m.h - m.d) / 2;
    final travel = m.w - m.h;
    final thumb = RubberBody(
      controller: _thumb,
      circle: true,
      color: widget.thumbColor ?? RubberColor.frost,
      interactive: false,
      elevation: 0.9,
      squishiness: 0.8,
    );
    return SizedBox(
      width: m.w,
      height: m.h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: RubberBody(
              controller: _track,
              inset: true,
              circle: true,
              interactive: false,
              texture: RubberTexture.none,
              elevation: 0,
              squishiness: 0.6,
              focused: _focused,
              ringColor: _hovered && _enabled
                  ? theme.focusRing.withValues(alpha: 0.3)
                  : null,
              ringWidth: 1,
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _FillPainter(
                    state: this,
                    color: theme.resolve(widget.color ?? theme.primary),
                    glow: theme.glow,
                    pad: pad,
                    travel: travel,
                    d: m.d,
                  ),
                ),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _frame,
            builder: (context, child) {
              final g = _geometry(pad, travel, m.d, m.w);
              return Positioned(
                left: g.cx - m.d / 2,
                top: pad,
                width: m.d,
                height: m.d,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(g.sx, g.sy, 1),
                  child: child,
                ),
              );
            },
            child: thumb,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final m = _m;

    Widget control = Listener(
      onPointerDown: (_) => _pressDown(),
      onPointerUp: (_) => _pressUp(),
      onPointerCancel: (_) => _pressUp(),
      child: GestureDetector(
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: _enabled ? _dragStart : null,
        onHorizontalDragUpdate: _enabled ? _dragUpdate : null,
        onHorizontalDragEnd: _enabled ? _dragEnd : null,
        onHorizontalDragCancel: _enabled
            ? () => _dragEnd(DragEndDetails(primaryVelocity: 0))
            : null,
        child: RepaintBoundary(child: _buildSwitch(theme)),
      ),
    );

    Widget result = control;
    if (widget.label != null || widget.description != null) {
      Widget text = Padding(
        padding: EdgeInsets.only(top: math.max(0, (m.h - 19) / 2)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.label != null)
              DefaultTextStyle.merge(
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
                child: widget.label!,
              ),
            if (widget.description != null) ...[
              const SizedBox(height: 3),
              DefaultTextStyle.merge(
                style: theme.typography.small.copyWith(
                  color: theme.mutedForeground,
                  fontWeight: FontWeight.w400,
                ),
                child: widget.description!,
              ),
            ],
          ],
        ),
      );
      text = widget.expand ? Expanded(child: text) : Flexible(child: text);
      result = Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: widget.labelBefore
            ? [text, const SizedBox(width: 14), control]
            : [control, const SizedBox(width: 10), text],
      );
    }

    return MergeSemantics(
      child: Semantics(
        toggled: widget.value,
        enabled: _enabled,
        label: widget.semanticLabel,
        child: FocusableActionDetector(
          enabled: _enabled,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          mouseCursor: _enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.forbidden,
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          onShowHoverHighlight: (v) => setState(() => _hovered = v),
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _toggle();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _enabled ? _toggle : null,
            child: RubberFade(opacity: _enabled ? 1 : 0.5, child: result),
          ),
        ),
      ),
    );
  }
}

/// The rubber that fills the track behind the ball, growing with it.
class _FillPainter extends CustomPainter {
  _FillPainter({
    required this.state,
    required this.color,
    required this.glow,
    required this.pad,
    required this.travel,
    required this.d,
  }) : super(repaint: state._frame);

  final _RubberSwitchState state;
  final RubberColor color;
  final bool glow;
  final double pad;
  final double travel;
  final double d;

  static List<double> _stops(int n) => [
    for (var i = 0; i < n; i++) n == 1 ? 0.0 : i / (n - 1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final a = state._pos.x.clamp(0.0, 1.0);
    if (a <= 0.003) return;
    final alpha = 1 - (1 - a) * (1 - a);
    final g = state._geometry(pad, travel, d, size.width);
    const inset = 2.0;
    final right = math.min(
      size.width - inset,
      g.cx + d * g.sx / 2 + pad - inset,
    );
    final rect = Rect.fromLTRB(
      inset,
      inset,
      math.max(size.height - inset, right),
      size.height - inset,
    );
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));

    if (glow) {
      canvas.drawRRect(
        rr,
        Paint()
          ..color = color.colors.first.withValues(alpha: 0.4 * alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    final colors = [
      for (final c in color.colors) c.withValues(alpha: c.a * alpha * 0.96),
    ];
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(size.width, size.height),
          colors,
          _stops(colors.length),
        ),
    );
    canvas.save();
    canvas.clipRRect(rr);
    // Shadow under the upper lip of the well, so the fill sits inside it.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            color.deep.withValues(alpha: (glow ? 0.45 : 0.3) * alpha),
            color.deep.withValues(alpha: 0),
          ],
          [0.0, 0.55],
        ),
    );
    // A soft glossy streak.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          rect.left + rect.height * 0.35,
          rect.top + rect.height * 0.5,
          math.max(0, rect.width - rect.height * 0.7),
          rect.height * 0.22,
        ),
        Radius.circular(rect.height * 0.11),
      ),
      Paint()..color = color.rim.withValues(alpha: 0.35 * alpha),
    );
    canvas.restore();
    // The lower lip catches the light.
    canvas.drawRRect(
      rr.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            color.rim.withValues(alpha: 0),
            color.rim.withValues(alpha: 0.75 * alpha),
          ],
          [0.5, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(_FillPainter old) =>
      old.color != color ||
      old.glow != glow ||
      old.pad != pad ||
      old.travel != travel ||
      old.d != d ||
      old.state != state;
}
