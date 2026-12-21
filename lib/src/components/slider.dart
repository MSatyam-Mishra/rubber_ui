import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// The two ends of a [RubberSliderRange], e.g. `(start: 20, end: 80)`.
typedef RubberSliderRangeValues = ({double start, double end});

/// A rubber slider for picking a value from a range.
///
/// The track is a well pressed into the page and the filled part is raised
/// rubber that jiggles as it grows. The thumb is a rubber ball: it squashes
/// when you grab it, stretches along the track with the speed of the drag
/// and flattens against the ends. With [step] or [divisions] it snaps from
/// step to step on a spring, overshooting and wobbling into place.
///
/// Keyboard: arrows nudge by one step, Page Up / Page Down by ten, Home and
/// End jump to the ends.
class RubberSlider extends StatelessWidget {
  const RubberSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.step,
    this.divisions,
    this.axis = Axis.horizontal,
    this.color,
    this.thumbColor,
    this.trackHeight = 8,
    this.thumbSize = 20,
    this.ticks = false,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.semanticFormatter,
  }) : assert(max > min);

  final double value;

  /// Null disables the slider.
  final ValueChanged<double>? onChanged;

  /// Called when the user grabs the thumb.
  final ValueChanged<double>? onChangeStart;

  /// Called with the final value when the user lets go (or after a key press).
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;

  /// Snap to multiples of [step] (from [min]). Takes precedence over [divisions].
  final double? step;

  /// Snap to this many equal steps between [min] and [max].
  final int? divisions;

  /// A vertical slider has [min] at the bottom; give it a bounded height.
  final Axis axis;

  /// Rubber of the fill. Defaults to the theme's primary.
  final RubberColor? color;

  /// Rubber of the thumb. Defaults to frosted white rubber.
  final RubberColor? thumbColor;

  /// Thickness of the track.
  final double trackHeight;

  /// Diameter of the thumb.
  final double thumbSize;

  /// Draw a dot at every step (when there are at most 100).
  final bool ticks;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  /// How the value is read out by screen readers.
  final String Function(double value)? semanticFormatter;

  @override
  Widget build(BuildContext context) {
    final changed = onChanged;
    final start = onChangeStart;
    final end = onChangeEnd;
    return _SliderCore(
      values: [value],
      onChanged: changed == null ? null : (v) => changed(v[0]),
      onChangeStart: start == null ? null : (v) => start(v[0]),
      onChangeEnd: end == null ? null : (v) => end(v[0]),
      min: min,
      max: max,
      step: step,
      divisions: divisions,
      axis: axis,
      color: color,
      thumbColor: thumbColor,
      trackHeight: trackHeight,
      thumbSize: thumbSize,
      ticks: ticks,
      focusNodes: [focusNode],
      autofocus: autofocus,
      semanticLabels: [semanticLabel],
      semanticFormatter: semanticFormatter,
    );
  }
}

/// A rubber slider with two thumbs that select a range.
///
/// The raised fill stretches between the thumbs; each thumb is its own Tab
/// stop and they cannot cross. Same physics as [RubberSlider].
class RubberSliderRange extends StatelessWidget {
  const RubberSliderRange({
    super.key,
    required this.values,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.step,
    this.divisions,
    this.axis = Axis.horizontal,
    this.color,
    this.thumbColor,
    this.trackHeight = 8,
    this.thumbSize = 20,
    this.ticks = false,
    this.startFocusNode,
    this.endFocusNode,
    this.autofocus = false,
    this.startSemanticLabel = 'Minimum',
    this.endSemanticLabel = 'Maximum',
    this.semanticFormatter,
  }) : assert(max > min);

  final RubberSliderRangeValues values;

  /// Null disables the slider.
  final ValueChanged<RubberSliderRangeValues>? onChanged;
  final ValueChanged<RubberSliderRangeValues>? onChangeStart;
  final ValueChanged<RubberSliderRangeValues>? onChangeEnd;
  final double min;
  final double max;

  /// Snap to multiples of [step] (from [min]). Takes precedence over [divisions].
  final double? step;

  /// Snap to this many equal steps between [min] and [max].
  final int? divisions;
  final Axis axis;
  final RubberColor? color;
  final RubberColor? thumbColor;
  final double trackHeight;
  final double thumbSize;

  /// Draw a dot at every step (when there are at most 100).
  final bool ticks;
  final FocusNode? startFocusNode;
  final FocusNode? endFocusNode;
  final bool autofocus;
  final String? startSemanticLabel;
  final String? endSemanticLabel;
  final String Function(double value)? semanticFormatter;

  @override
  Widget build(BuildContext context) {
    final changed = onChanged;
    final start = onChangeStart;
    final end = onChangeEnd;
    RubberSliderRangeValues pair(List<double> v) => (start: v[0], end: v[1]);
    return _SliderCore(
      values: [values.start, values.end],
      onChanged: changed == null ? null : (v) => changed(pair(v)),
      onChangeStart: start == null ? null : (v) => start(pair(v)),
      onChangeEnd: end == null ? null : (v) => end(pair(v)),
      min: min,
      max: max,
      step: step,
      divisions: divisions,
      axis: axis,
      color: color,
      thumbColor: thumbColor,
      trackHeight: trackHeight,
      thumbSize: thumbSize,
      ticks: ticks,
      focusNodes: [startFocusNode, endFocusNode],
      autofocus: autofocus,
      semanticLabels: [startSemanticLabel, endSemanticLabel],
      semanticFormatter: semanticFormatter,
    );
  }
}

enum _SliderKey { increase, decrease, pageUp, pageDown, home, end }

class _SliderKeyIntent extends Intent {
  const _SliderKeyIntent(this.key);

  final _SliderKey key;
}

/// A damped spring along one axis.
class _Spring {
  _Spring(this.x) : target = x;

  double x;
  double target;
  double v = 0;
  double k = 500;
  double zeta = 0.45;

  void step(double dt) {
    final a = -k * (x - target) - 2 * math.sqrt(k) * zeta * v;
    v += a * dt;
    x += v * dt;
  }

  bool settled(double eps) => (x - target).abs() < eps && v.abs() < eps * 10;

  void snap() {
    x = target;
    v = 0;
  }
}

class _SliderCore extends StatefulWidget {
  const _SliderCore({
    required this.values,
    required this.onChanged,
    required this.onChangeStart,
    required this.onChangeEnd,
    required this.min,
    required this.max,
    required this.step,
    required this.divisions,
    required this.axis,
    required this.color,
    required this.thumbColor,
    required this.trackHeight,
    required this.thumbSize,
    required this.ticks,
    required this.focusNodes,
    required this.autofocus,
    required this.semanticLabels,
    required this.semanticFormatter,
  });

  final List<double> values;
  final ValueChanged<List<double>>? onChanged;
  final ValueChanged<List<double>>? onChangeStart;
  final ValueChanged<List<double>>? onChangeEnd;
  final double min;
  final double max;
  final double? step;
  final int? divisions;
  final Axis axis;
  final RubberColor? color;
  final RubberColor? thumbColor;
  final double trackHeight;
  final double thumbSize;
  final bool ticks;
  final List<FocusNode?> focusNodes;
  final bool autofocus;
  final List<String?> semanticLabels;
  final String Function(double value)? semanticFormatter;

  @override
  State<_SliderCore> createState() => _SliderCoreState();
}

class _SliderCoreState extends State<_SliderCore>
    with SingleTickerProviderStateMixin {
  static const Map<ShortcutActivator, Intent>
  _shortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowRight): _SliderKeyIntent(
      _SliderKey.increase,
    ),
    SingleActivator(LogicalKeyboardKey.arrowUp): _SliderKeyIntent(
      _SliderKey.increase,
    ),
    SingleActivator(LogicalKeyboardKey.arrowLeft): _SliderKeyIntent(
      _SliderKey.decrease,
    ),
    SingleActivator(LogicalKeyboardKey.arrowDown): _SliderKeyIntent(
      _SliderKey.decrease,
    ),
    SingleActivator(LogicalKeyboardKey.pageUp): _SliderKeyIntent(
      _SliderKey.pageUp,
    ),
    SingleActivator(LogicalKeyboardKey.pageDown): _SliderKeyIntent(
      _SliderKey.pageDown,
    ),
    SingleActivator(LogicalKeyboardKey.home): _SliderKeyIntent(_SliderKey.home),
    SingleActivator(LogicalKeyboardKey.end): _SliderKeyIntent(_SliderKey.end),
  };

  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  final List<_Spring> _pos = [];
  final List<_Spring> _grab = [];
  final List<RubberController> _thumbs = [];
  final List<FocusNode> _ownFocus = [];
  List<double> _live = [];
  final Set<int> _focusVisible = {};
  int? _active;
  bool _dragging = false;
  bool _hovered = false;
  Duration _last = Duration.zero;
  Size _box = Size.zero;
  double _length = 1;

  int get _n => _live.length;
  bool get _enabled => widget.onChanged != null;
  bool get _horizontal => widget.axis == Axis.horizontal;
  double get _span => widget.max - widget.min;
  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  double? get _stepSize {
    final s = widget.step;
    if (s != null && s > 0) return s;
    final d = widget.divisions;
    if (d != null && d > 0) return _span / d;
    return null;
  }

  double _frac(double v) =>
      _span <= 0 ? 0 : ((v - widget.min) / _span).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _live = [for (final v in widget.values) v.clamp(widget.min, widget.max)];
    _pos
      ..clear()
      ..addAll([for (final v in _live) _Spring(_frac(v))]);
    _grab
      ..clear()
      ..addAll([for (final _ in _live) _Spring(0)]);
    while (_thumbs.length < _live.length) {
      _thumbs.add(RubberController());
    }
  }

  @override
  void didUpdateWidget(_SliderCore oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.values.length != _live.length) {
      _active = null;
      _dragging = false;
      _reset();
      return;
    }
    final rangeChanged =
        oldWidget.min != widget.min || oldWidget.max != widget.max;
    for (var i = 0; i < _n; i++) {
      final v = widget.values[i].clamp(widget.min, widget.max);
      if (v != _live[i] || rangeChanged) {
        _live[i] = v;
        if (!(_dragging && _active == i)) {
          _seek(i, _frac(v), k: 520, zeta: 0.42);
        }
      }
    }
    if (!_enabled && (_dragging || _active != null)) {
      _dragging = false;
      _release();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    for (final f in _ownFocus) {
      f.dispose();
    }
    super.dispose();
  }

  FocusNode _focusFor(int i) {
    final given = i < widget.focusNodes.length ? widget.focusNodes[i] : null;
    if (given != null) return given;
    while (_ownFocus.length <= i) {
      _ownFocus.add(
        FocusNode(debugLabel: 'RubberSlider thumb ${_ownFocus.length}'),
      );
    }
    return _ownFocus[i];
  }

  // ----------------------------------------------------------------- physics

  void _seek(int i, double f, {required double k, required double zeta}) {
    final s = _pos[i];
    s.target = f;
    s.k = k;
    s.zeta = zeta;
    if (_reduceMotion) {
      s.snap();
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
    for (var s = 0; s < steps; s++) {
      for (var i = 0; i < _n; i++) {
        _pos[i].step(h);
        _grab[i].step(h);
      }
    }
    _frame.value++;
    final eps = 0.06 / math.max(1, _length);
    var settled = true;
    for (var i = 0; i < _n; i++) {
      if (!_pos[i].settled(eps) || !_grab[i].settled(1e-3)) settled = false;
    }
    if (settled && !_dragging) {
      for (var i = 0; i < _n; i++) {
        _pos[i].snap();
        _grab[i].snap();
      }
      _frame.value++;
      _ticker.stop();
    }
  }

  // ------------------------------------------------------------------ values

  double _snap(double v) {
    var x = v.clamp(widget.min, widget.max);
    final s = _stepSize;
    if (s != null) {
      x = widget.min + ((x - widget.min) / s).round() * s;
      x = double.parse(x.clamp(widget.min, widget.max).toStringAsFixed(9));
    }
    return x;
  }

  double _bound(int i, double v) {
    if (_n == 2) return i == 0 ? math.min(v, _live[1]) : math.max(v, _live[0]);
    return v;
  }

  double _valueAt(Offset local) {
    final r = widget.thumbSize / 2;
    final p = _horizontal ? local.dx - r : _box.height - r - local.dy;
    final f = _length <= 0 ? 0.0 : (p / _length).clamp(0.0, 1.0);
    return widget.min + f * _span;
  }

  int _pick(double v) {
    if (_n == 1) return 0;
    final d0 = (v - _live[0]).abs(), d1 = (v - _live[1]).abs();
    if (d0 < d1) return 0;
    if (d1 < d0) return 1;
    return v < _live[0] ? 0 : 1;
  }

  void _moveTo(int i, Offset local, {bool jump = false}) {
    final v = _bound(i, _snap(_valueAt(local)));
    final stepped = _stepSize != null;
    if (jump) {
      _seek(i, _frac(v), k: 480, zeta: 0.4);
    } else {
      _seek(i, _frac(v), k: stepped ? 620 : 1500, zeta: stepped ? 0.34 : 0.8);
    }
    if (v != _live[i]) {
      _live[i] = v;
      widget.onChanged?.call(List<double>.of(_live));
    }
  }

  // ------------------------------------------------------------- interaction

  void _down(PointerDownEvent event) {
    if (!_enabled || _active != null) return;
    final i = _pick(_valueAt(event.localPosition));
    _active = i;
    _grab[i]
      ..target = 1
      ..k = 480
      ..zeta = 0.32;
    _thumbs[i].jiggle(0.35);
    if (_reduceMotion) {
      _grab[i].snap();
      _frame.value++;
    } else {
      _wake();
    }
  }

  void _release() {
    final i = _active;
    _active = null;
    if (i == null || i >= _n) return;
    _grab[i].target = 0;
    if (_reduceMotion) {
      _grab[i].snap();
      _frame.value++;
    } else {
      _wake();
    }
  }

  void _dragStart(DragStartDetails details) {
    if (!_enabled) return;
    final i = _active ??= _pick(_valueAt(details.localPosition));
    _dragging = true;
    widget.onChangeStart?.call(List<double>.of(_live));
    _moveTo(i, details.localPosition);
  }

  void _dragUpdate(DragUpdateDetails details) {
    final i = _active;
    if (!_dragging || i == null) return;
    _moveTo(i, details.localPosition);
  }

  void _dragEnd() {
    if (!_dragging) return;
    _dragging = false;
    _release();
    widget.onChangeEnd?.call(List<double>.of(_live));
  }

  void _tapUp(TapUpDetails details) {
    if (!_enabled) return;
    final i = _active ?? _pick(_valueAt(details.localPosition));
    _active = i;
    widget.onChangeStart?.call(List<double>.of(_live));
    _moveTo(i, details.localPosition, jump: true);
    _release();
    widget.onChangeEnd?.call(List<double>.of(_live));
  }

  void _nudge(int i, _SliderKey key) {
    if (!_enabled || i >= _n) return;
    final s = _stepSize ?? _span / 100;
    final page = math.min(_span, math.max(s, _span / 10));
    var v = switch (key) {
      _SliderKey.increase => _live[i] + s,
      _SliderKey.decrease => _live[i] - s,
      _SliderKey.pageUp => _live[i] + page,
      _SliderKey.pageDown => _live[i] - page,
      _SliderKey.home => widget.min,
      _SliderKey.end => widget.max,
    };
    v = _bound(i, _snap(v));
    _thumbs[i].jiggle(0.3);
    if (v == _live[i]) return;
    _live[i] = v;
    _seek(i, _frac(v), k: 520, zeta: 0.4);
    widget.onChanged!(List<double>.of(_live));
    widget.onChangeEnd?.call(List<double>.of(_live));
  }

  // --------------------------------------------------------------- semantics

  String _format(double v) {
    final f = widget.semanticFormatter;
    if (f != null) return f(v);
    if (widget.min == 0 && widget.max == 1) return '${(v * 100).round()}%';
    final s = _stepSize;
    var decimals = 0;
    if (s != null) {
      final text = s.toStringAsFixed(6).replaceFirst(RegExp(r'0+$'), '');
      final dot = text.indexOf('.');
      decimals = dot < 0 ? 0 : math.min(4, text.length - dot - 1);
    } else if (_span <= 10) {
      decimals = 2;
    }
    return v.toStringAsFixed(decimals);
  }

  // ------------------------------------------------------------------ layout

  /// Distance of thumb [i]'s resting centre from the min end, in pixels.
  double _center(int i) =>
      widget.thumbSize / 2 + _pos[i].x.clamp(0.0, 1.0) * _length;

  ({Offset center, double sx, double sy}) _thumbGeometry(int i) {
    final t = widget.thumbSize;
    final x = _pos[i].x;
    final rest = x.clamp(0.0, 1.0);
    final over = (x - rest) * _length;
    final squash = (over.abs() / t * 1.3).clamp(0.0, 0.4);
    final stretch = (_pos[i].v.abs() * _length / 1400).clamp(0.0, 0.32);
    final g = _grab[i].x.clamp(-0.4, 1.4);
    final along = (1 + 0.16 * g) * (1 + stretch) * (1 - squash);
    final across = (1 - 0.13 * g) * (1 - 0.35 * stretch) * (1 + 0.5 * squash);
    var c = t / 2 + rest * _length;
    // Flatten against the end instead of sliding past it.
    if (over > 0) {
      c += (t - t * along) / 2;
    } else if (over < 0) {
      c -= (t - t * along) / 2;
    }
    final center = _horizontal
        ? Offset(c, _box.height / 2)
        : Offset(_box.width / 2, _box.height - c);
    return (
      center: center,
      sx: _horizontal ? along : across,
      sy: _horizontal ? across : along,
    );
  }

  Rect get _trackRect {
    final th = widget.trackHeight;
    return _horizontal
        ? Rect.fromLTWH(0, (_box.height - th) / 2, _box.width, th)
        : Rect.fromLTWH((_box.width - th) / 2, 0, th, _box.height);
  }

  /// The filled part, along the main axis: from the min end (or the first
  /// thumb) to the (last) thumb.
  ({double lo, double hi}) get _fillSpan {
    final th = widget.trackHeight;
    double lo, hi;
    if (_n == 1) {
      lo = 0;
      hi = math.max(th, _center(0));
    } else {
      lo = _center(0);
      hi = _center(_n - 1);
      if (hi - lo < th) {
        final m = (lo + hi) / 2;
        lo = m - th / 2;
        hi = m + th / 2;
      }
    }
    return (lo: lo, hi: hi);
  }

  Rect _alongTrack(double lo, double hi) {
    final track = _trackRect;
    return _horizontal
        ? Rect.fromLTRB(lo, track.top, hi, track.bottom)
        : Rect.fromLTRB(
            track.left,
            _box.height - hi,
            track.right,
            _box.height - lo,
          );
  }

  Widget _buildThumb(RubberThemeData theme, int i) {
    final color = widget.color ?? theme.primary;
    final s = _stepSize ?? _span / 100;
    final label = i < widget.semanticLabels.length
        ? widget.semanticLabels[i]
        : null;
    return Semantics(
      container: true,
      slider: true,
      enabled: _enabled,
      label: label,
      value: _format(_live[i]),
      increasedValue: _format(_bound(i, _snap(_live[i] + s))),
      decreasedValue: _format(_bound(i, _snap(_live[i] - s))),
      onIncrease: _enabled ? () => _nudge(i, _SliderKey.increase) : null,
      onDecrease: _enabled ? () => _nudge(i, _SliderKey.decrease) : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: _focusFor(i),
        autofocus: widget.autofocus && i == 0,
        mouseCursor: _enabled
            ? SystemMouseCursors.grab
            : SystemMouseCursors.forbidden,
        onShowFocusHighlight: (v) =>
            setState(() => v ? _focusVisible.add(i) : _focusVisible.remove(i)),
        shortcuts: _shortcuts,
        actions: <Type, Action<Intent>>{
          _SliderKeyIntent: CallbackAction<_SliderKeyIntent>(
            onInvoke: (intent) {
              _nudge(i, intent.key);
              return null;
            },
          ),
        },
        child: RubberBody(
          controller: _thumbs[i],
          circle: true,
          color: widget.thumbColor ?? RubberColor.frost,
          interactive: false,
          elevation: 1,
          squishiness: 0.8,
          focused: _focusVisible.contains(i),
          ringColor: (theme.glow ? color.colors.first : color.deep).withValues(
            alpha: theme.glow ? 0.7 : 0.4,
          ),
          ringWidth: 1.4,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _buildStack(RubberThemeData theme) {
    final color = widget.color ?? theme.primary;
    final t = widget.thumbSize;
    final s = _stepSize;
    final tickCount = s == null ? 0 : (_span / s).round();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fromRect(
          rect: _trackRect,
          child: RubberBody(
            inset: true,
            circle: true,
            interactive: false,
            texture: RubberTexture.none,
            elevation: 0,
            squishiness: 0.5,
            ringColor: _hovered && _enabled
                ? theme.focusRing.withValues(alpha: 0.28)
                : null,
            ringWidth: 1,
          ),
        ),
        AnimatedBuilder(
          animation: _frame,
          builder: (context, child) {
            final span = _fillSpan;
            return Positioned.fromRect(
              rect: _alongTrack(span.lo, span.hi),
              child: child!,
            );
          },
          child: RubberBody(
            color: color,
            circle: true,
            interactive: false,
            elevation: 0.5,
            squishiness: 0.7,
          ),
        ),
        if (widget.ticks && tickCount > 0 && tickCount <= 100)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _TickPainter(
                    state: this,
                    count: tickCount,
                    color: theme.mutedForeground,
                    onColor: color.on,
                  ),
                ),
              ),
            ),
          ),
        for (var i = 0; i < _n; i++)
          AnimatedBuilder(
            animation: _frame,
            builder: (context, child) {
              final g = _thumbGeometry(i);
              return Positioned(
                left: g.center.dx - t / 2,
                top: g.center.dy - t / 2,
                width: t,
                height: t,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(g.sx, g.sy, 1),
                  child: child,
                ),
              );
            },
            child: _buildThumb(theme, i),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final cross = math.max(widget.thumbSize, widget.trackHeight) + 8;
    return LayoutBuilder(
      builder: (context, constraints) {
        final main = _horizontal
            ? (constraints.hasBoundedWidth ? constraints.maxWidth : 240.0)
            : (constraints.hasBoundedHeight ? constraints.maxHeight : 200.0);
        _box = _horizontal ? Size(main, cross) : Size(cross, main);
        _length = math.max(1.0, main - widget.thumbSize);
        return RubberFade(
          opacity: _enabled ? 1 : 0.5,
          child: MouseRegion(
            cursor: _enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.forbidden,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: Listener(
              onPointerDown: _down,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onHorizontalDragStart: _enabled && _horizontal
                    ? _dragStart
                    : null,
                onHorizontalDragUpdate: _enabled && _horizontal
                    ? _dragUpdate
                    : null,
                onHorizontalDragEnd: _enabled && _horizontal
                    ? (_) => _dragEnd()
                    : null,
                onHorizontalDragCancel: _enabled && _horizontal
                    ? _dragCancel
                    : null,
                onVerticalDragStart: _enabled && !_horizontal
                    ? _dragStart
                    : null,
                onVerticalDragUpdate: _enabled && !_horizontal
                    ? _dragUpdate
                    : null,
                onVerticalDragEnd: _enabled && !_horizontal
                    ? (_) => _dragEnd()
                    : null,
                onVerticalDragCancel: _enabled && !_horizontal
                    ? _dragCancel
                    : null,
                onTapUp: _enabled ? _tapUp : null,
                onTapCancel: _enabled ? _deferRelease : null,
                child: RepaintBoundary(
                  child: SizedBox.fromSize(
                    size: _box,
                    child: _buildStack(theme),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _dragCancel() {
    if (_dragging) {
      _dragEnd();
    } else {
      _deferRelease();
    }
  }

  /// A gesture lost the arena. Releases the grabbed thumb after this frame,
  /// unless the winning gesture (a drag or a tap) has taken it over.
  void _deferRelease() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_dragging) _release();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }
}

/// Dots at every step; the ones on the fill use the fill's content color.
class _TickPainter extends CustomPainter {
  _TickPainter({
    required this.state,
    required this.count,
    required this.color,
    required this.onColor,
  }) : super(repaint: state._frame);

  final _SliderCoreState state;
  final int count;
  final Color color;
  final Color onColor;

  @override
  void paint(Canvas canvas, Size size) {
    final track = state._trackRect;
    final span = state._fillSpan;
    final r = state.widget.thumbSize / 2;
    final dot = math.max(1.2, state.widget.trackHeight * 0.17);
    for (var k = 0; k <= count; k++) {
      final along = r + k / count * state._length;
      final on = along >= span.lo - 0.5 && along <= span.hi + 0.5;
      final p = state._horizontal
          ? Offset(along, track.center.dy)
          : Offset(track.center.dx, size.height - along);
      canvas.drawCircle(
        p,
        dot,
        Paint()
          ..color = (on ? onColor : color).withValues(alpha: on ? 0.45 : 0.4),
      );
    }
  }

  @override
  bool shouldRepaint(_TickPainter old) =>
      old.count != count ||
      old.color != color ||
      old.onColor != onColor ||
      old.state != state;
}
