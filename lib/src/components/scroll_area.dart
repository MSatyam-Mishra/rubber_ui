import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_layer.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// Builds the scrollable of a [RubberScrollArea.builder]; give [controller]
/// to it.
typedef RubberScrollAreaBuilder = Widget Function(
  BuildContext context,
  ScrollController controller,
);

/// A scrollable region with rubber scrollbars.
///
/// The scrollbar is an inset rubber well with a raised rubber thumb. The
/// thumb stretches along its track when you scroll or drag fast (its tail
/// lags behind), squashes and bulges when the content is pulled past either
/// end, and can be dragged; tapping the track pages towards the tap. It
/// fades in while the pointer is over the area or the content scrolls.
///
/// The default constructor makes [child] scrollable; use
/// [RubberScrollArea.builder] to wrap your own scrollable (a `ListView`,
/// `GridView`...) built with the given controller.
class RubberScrollArea extends StatefulWidget {
  const RubberScrollArea({
    super.key,
    required Widget this.child,
    this.controller,
    this.scrollDirection = Axis.vertical,
    this.padding,
    this.physics,
    this.thickness = 10,
    this.alwaysShowScrollbar = false,
    this.thumbColor,
  }) : builder = null;

  /// Wraps the scrollable returned by [builder]; it must use the controller
  /// it is given and scroll along [scrollDirection].
  const RubberScrollArea.builder({
    super.key,
    required RubberScrollAreaBuilder this.builder,
    this.controller,
    this.scrollDirection = Axis.vertical,
    this.thickness = 10,
    this.alwaysShowScrollbar = false,
    this.thumbColor,
  }) : child = null,
       padding = null,
       physics = null;

  /// Content to scroll (default constructor).
  final Widget? child;

  /// Builds a custom scrollable ([RubberScrollArea.builder]).
  final RubberScrollAreaBuilder? builder;

  /// One is created when omitted.
  final ScrollController? controller;
  final Axis scrollDirection;

  /// Padding around [child] inside the scroll view.
  final EdgeInsetsGeometry? padding;

  /// Defaults to bouncing physics, so the content stretches like rubber at
  /// the ends (with a touch screen or a trackpad).
  final ScrollPhysics? physics;

  /// Width of the scrollbar track (height when horizontal).
  final double thickness;

  /// Keep the scrollbar visible instead of fading it out when idle.
  final bool alwaysShowScrollbar;

  /// Rubber of the thumb. Defaults to the theme's primary.
  final RubberColor? thumbColor;

  @override
  State<RubberScrollArea> createState() => _RubberScrollAreaState();
}

class _Pulse extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _RubberScrollAreaState extends State<RubberScrollArea>
    with TickerProviderStateMixin {
  ScrollController? _ownController;
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    reverseDuration: const Duration(milliseconds: 420),
  );
  late final Ticker _ticker = createTicker(_tick);
  final _Pulse _pulse = _Pulse();
  final GlobalKey _trackKey = GlobalKey();
  Timer? _hideTimer;

  bool _canScroll = false;
  bool _hoverArea = false;
  bool _hoverTrack = false;
  bool _dragging = false;

  // Motion state.
  Duration _last = Duration.zero;
  double _accum = 0;
  double _velocity = 0;
  double _direction = 1;
  double _stretch = 0, _stretchV = 0;
  double _squash = 0, _squashV = 0;
  bool _squashAtEnd = false;
  double _overdrag = 0;

  // Thumb drag.
  double _dragStartPixels = 0;
  double _dragAccum = 0;

  ScrollController get _controller =>
      widget.controller ?? (_ownController ??= ScrollController());

  bool get _vertical => widget.scrollDirection == Axis.vertical;

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  ScrollPosition? get _position {
    final c = _controller;
    if (!c.hasClients || c.positions.length != 1) return null;
    final p = c.position;
    if (!p.hasContentDimensions || !p.hasPixels || !p.hasViewportDimension) {
      return null;
    }
    return p;
  }

  @override
  void initState() {
    super.initState();
    if (widget.alwaysShowScrollbar) _fade.value = 1;
    SchedulerBinding.instance.addPostFrameCallback((_) => _syncMetrics());
  }

  @override
  void didUpdateWidget(RubberScrollArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.alwaysShowScrollbar && !oldWidget.alwaysShowScrollbar) {
      _fade.forward();
    }
    if (!widget.alwaysShowScrollbar && oldWidget.alwaysShowScrollbar) {
      _scheduleHide();
    }
    SchedulerBinding.instance.addPostFrameCallback((_) => _syncMetrics());
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _ticker.dispose();
    _fade.dispose();
    _pulse.dispose();
    _ownController?.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(fn);
      });
    } else {
      setState(fn);
    }
  }

  void _syncMetrics() {
    if (!mounted) return;
    final p = _position;
    final can = p != null && p.maxScrollExtent - p.minScrollExtent > 0.5;
    if (can != _canScroll) _safeSetState(() => _canScroll = can);
    _pulse.ping();
  }

  // ----------------------------------------------------------- visibility

  void _show() {
    _hideTimer?.cancel();
    if (_fade.status != AnimationStatus.forward && _fade.value < 1) {
      _fade.forward();
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (widget.alwaysShowScrollbar) return;
    _hideTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted || _hoverArea || _dragging || widget.alwaysShowScrollbar) {
        return;
      }
      _fade.reverse();
    });
  }

  void _activity() {
    _show();
    if (!_hoverArea && !_dragging) _scheduleHide();
  }

  // -------------------------------------------------------------- physics

  void _wake() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _kick(double amount, bool atEnd) {
    if (_reduceMotion) return;
    _squashAtEnd = atEnd;
    _squashV += math.min(520, amount.abs() * 9 + 140);
    _wake();
  }

  double _overscroll(ScrollPosition p) {
    if (p.pixels < p.minScrollExtent) return p.pixels - p.minScrollExtent;
    if (p.pixels > p.maxScrollExtent) return p.pixels - p.maxScrollExtent;
    return 0;
  }

  static double _rubber(double x, double dim) =>
      (1 - 1 / (x * 0.55 / dim + 1)) * dim;

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    dt = math.min(dt, 1 / 30);
    final p = _position;

    // Smoothed scroll velocity (content pixels per second).
    final inst = _accum / dt;
    _accum = 0;
    if (inst.abs() > 1) _direction = inst.sign;
    _velocity += (inst - _velocity) * (1 - math.exp(-dt * 16));

    final reduce = _reduceMotion;
    final viewport = p?.viewportDimension ?? 300;
    final stretchTarget = reduce
        ? 0.0
        : (_velocity.abs() / (viewport * 7)).clamp(0.0, 0.5);

    var squashTarget = 0.0;
    if (!reduce && p != null) {
      final over = _overscroll(p);
      if (over != 0) {
        squashTarget = over.abs() * 0.55;
        _squashAtEnd = over > 0;
      }
      if (_overdrag != 0) {
        squashTarget += _rubber(_overdrag.abs(), 40);
        _squashAtEnd = _overdrag > 0;
      }
    }

    final steps = (dt * 240).ceil();
    final h = dt / steps;
    for (var i = 0; i < steps; i++) {
      const ks = 260.0, kq = 520.0;
      _stretchV +=
          (-ks * (_stretch - stretchTarget) -
              2 * math.sqrt(ks) * 0.55 * _stretchV) *
          h;
      _stretch += _stretchV * h;
      _squashV +=
          (-kq * (_squash - squashTarget) -
              2 * math.sqrt(kq) * 0.3 * _squashV) *
          h;
      _squash += _squashV * h;
    }
    _pulse.ping();

    final settled =
        _velocity.abs() < 4 &&
        (_stretch - stretchTarget).abs() < 0.002 &&
        _stretchV.abs() < 0.01 &&
        (_squash - squashTarget).abs() < 0.05 &&
        _squashV.abs() < 0.5 &&
        squashTarget == 0 &&
        stretchTarget == 0;
    if (settled && !_dragging) {
      _velocity = 0;
      _stretch = _stretchV = 0;
      _squash = _squashV = 0;
      _pulse.ping();
      _ticker.stop();
    }
  }

  // ------------------------------------------------------------- geometry

  /// Track length available to the thumb, and the thumb's resting length.
  ({double avail, double length}) _base(Size track, ScrollPosition p) {
    const pad = 2.0;
    final along = _vertical ? track.height : track.width;
    final avail = math.max(0.0, along - 2 * pad);
    final extent = p.maxScrollExtent - p.minScrollExtent;
    final content = extent + p.viewportDimension;
    final ratio = content <= 0
        ? 1.0
        : (p.viewportDimension / content).clamp(0.0, 1.0);
    final length = math.min(avail, math.max(28.0, avail * ratio));
    return (avail: avail, length: length);
  }

  Rect _thumbRect(Size track) {
    final p = _position;
    if (p == null) return Rect.zero;
    const pad = 2.0;
    final b = _base(track, p);
    final avail = b.avail;
    var len = b.length;
    if (avail <= 0 || len <= 0) return Rect.zero;
    final extent = p.maxScrollExtent - p.minScrollExtent;
    final frac = extent <= 0
        ? 0.0
        : ((p.pixels - p.minScrollExtent) / extent).clamp(0.0, 1.0);
    var start = frac * (avail - len);
    var end = start + len;
    final cross = _vertical ? track.width : track.height;
    var thick = cross - (_hoverTrack || _dragging ? 2 : 4.5);

    // Pressed into an end: shorter and fatter, anchored at that end.
    if (_squash.abs() > 0.01) {
      final s = _squash.clamp(-len * 0.35, len * 0.6);
      final newLen = len - s;
      if (_squashAtEnd) {
        start = end - newLen;
      } else {
        end = start + newLen;
      }
      thick *= 1 + 0.5 * s / len;
      len = newLen;
    }
    // Moving fast: the tail lags behind, so the thumb stretches and thins.
    if (_stretch.abs() > 0.001) {
      final extra = len * _stretch;
      if (_direction >= 0) {
        start -= extra;
      } else {
        end += extra;
      }
      thick *= 1 - 0.3 * _stretch.clamp(0.0, 1.0);
    }
    start = start.clamp(0.0, avail);
    end = end.clamp(0.0, avail);
    if (end - start < 8) {
      final mid = (start + end) / 2;
      start = math.max(0, mid - 4);
      end = math.min(avail, start + 8);
    }
    thick = thick.clamp(3.0, cross);
    final offset = (cross - thick) / 2;
    return _vertical
        ? Rect.fromLTWH(offset, pad + start, thick, end - start)
        : Rect.fromLTWH(pad + start, offset, end - start, thick);
  }

  Size? get _trackSize {
    final box = _trackKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size : null;
  }

  // ------------------------------------------------------------- gestures

  void _dragStart(Offset local) {
    final p = _position;
    final size = _trackSize;
    if (p == null || size == null) return;
    final rect = _thumbRect(size);
    final along = _vertical ? local.dy : local.dx;
    final rStart = _vertical ? rect.top : rect.left;
    final rEnd = _vertical ? rect.bottom : rect.right;
    if (along < rStart || along > rEnd) {
      // Grabbed the track: bring the thumb's centre under the pointer first.
      final b = _base(size, p);
      final travel = math.max(1.0, b.avail - b.length);
      final frac = ((along - 2 - b.length / 2) / travel).clamp(0.0, 1.0);
      p.jumpTo(
        p.minScrollExtent + frac * (p.maxScrollExtent - p.minScrollExtent),
      );
    } else {
      p.jumpTo(p.pixels.clamp(p.minScrollExtent, p.maxScrollExtent));
    }
    _dragStartPixels = p.pixels;
    _dragAccum = 0;
    _overdrag = 0;
    _dragging = true;
    _show();
    _pulse.ping();
    _wake();
  }

  void _dragUpdate(double delta) {
    final p = _position;
    final size = _trackSize;
    if (p == null || size == null || !_dragging) return;
    final b = _base(size, p);
    final extent = p.maxScrollExtent - p.minScrollExtent;
    final scale = extent / math.max(1.0, b.avail - b.length);
    _dragAccum += delta;
    final desired = _dragStartPixels + _dragAccum * scale;
    final clamped = desired.clamp(p.minScrollExtent, p.maxScrollExtent);
    _overdrag = scale <= 0 ? 0 : (desired - clamped) / scale;
    if (clamped != p.pixels) p.jumpTo(clamped);
    _pulse.ping();
    _wake();
  }

  void _dragEnd() {
    if (!_dragging) return;
    _overdrag = 0;
    _dragging = false;
    _pulse.ping();
    if (!_hoverArea) _scheduleHide();
    _wake();
  }

  void _trackTap(Offset local) {
    final p = _position;
    final size = _trackSize;
    if (p == null || size == null) return;
    final rect = _thumbRect(size);
    final along = _vertical ? local.dy : local.dx;
    final before = along < (_vertical ? rect.top : rect.left);
    final after = along > (_vertical ? rect.bottom : rect.right);
    if (!before && !after) return;
    final target = (p.pixels + (after ? 1 : -1) * p.viewportDimension * 0.9)
        .clamp(p.minScrollExtent, p.maxScrollExtent);
    if (_reduceMotion) {
      p.jumpTo(target);
    } else {
      p.animateTo(
        target,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
    _activity();
  }

  /// The track sits above the scrollable, so it hands wheel events over.
  void _forwardSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final p = _position;
    if (p == null) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (e) {
      final d = e is PointerScrollEvent
          ? (_vertical ? e.scrollDelta.dy : e.scrollDelta.dx)
          : 0.0;
      if (d != 0) p.pointerScroll(d);
    });
  }

  /// Wheel scrolling against an end squashes the thumb into it.
  void _pointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final p = _position;
    if (p == null) return;
    final delta = _vertical ? event.scrollDelta.dy : event.scrollDelta.dx;
    if (delta == 0) return;
    if ((delta < 0 && p.pixels <= p.minScrollExtent) ||
        (delta > 0 && p.pixels >= p.maxScrollExtent)) {
      _kick(delta, delta > 0);
    }
    _activity();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != widget.scrollDirection) return false;
    if (n is ScrollUpdateNotification) {
      _accum += n.scrollDelta ?? 0;
      _activity();
      _wake();
    } else if (n is OverscrollNotification) {
      _kick(n.overscroll, n.overscroll > 0);
      _activity();
    }
    final can = n.metrics.maxScrollExtent - n.metrics.minScrollExtent > 0.5;
    if (can != _canScroll) _safeSetState(() => _canScroll = can);
    _pulse.ping();
    return false;
  }

  bool _onMetrics(ScrollMetricsNotification n) {
    if (n.depth != 0 || n.metrics.axis != widget.scrollDirection) return false;
    _syncMetrics();
    return false;
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    Widget scrollable = widget.builder != null
        ? widget.builder!(context, _controller)
        : SingleChildScrollView(
            controller: _controller,
            scrollDirection: widget.scrollDirection,
            padding: widget.padding,
            physics:
                widget.physics ??
                const BouncingScrollPhysics(
                  parent: RangeMaintainingScrollPhysics(),
                ),
            child: RubberContentLayer(child: widget.child),
          );
    scrollable = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: _onMetrics,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: scrollable,
        ),
      ),
    );

    final children = <Widget>[scrollable];
    if (_canScroll) {
      final t = widget.thickness;
      Widget bar = Stack(
        key: _trackKey,
        children: [
          Positioned.fill(
            child: RubberBody(
              inset: true,
              circle: true,
              interactive: false,
              texture: RubberTexture.none,
              elevation: 0,
              color: theme.surface,
            ),
          ),
          Positioned.fill(
            child: CustomSingleChildLayout(
              delegate: _ThumbLayout(_pulse, _thumbRect),
              child: RubberBody(
                circle: true,
                color: widget.thumbColor ?? theme.primary,
                elevation: 0.7,
                squishiness: 0.6,
              ),
            ),
          ),
        ],
      );
      bar = MouseRegion(
        cursor: SystemMouseCursors.basic,
        onEnter: (_) {
          _hoverTrack = true;
          _pulse.ping();
        },
        onExit: (_) {
          _hoverTrack = false;
          _pulse.ping();
        },
        child: Listener(
          onPointerSignal: _forwardSignal,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTapUp: (d) => _trackTap(d.localPosition),
            onVerticalDragStart: _vertical
                ? (d) => _dragStart(d.localPosition)
                : null,
            onVerticalDragUpdate: _vertical
                ? (d) => _dragUpdate(d.primaryDelta ?? 0)
                : null,
            onVerticalDragEnd: _vertical ? (_) => _dragEnd() : null,
            onVerticalDragCancel: _vertical ? _dragEnd : null,
            onHorizontalDragStart: _vertical
                ? null
                : (d) => _dragStart(d.localPosition),
            onHorizontalDragUpdate: _vertical
                ? null
                : (d) => _dragUpdate(d.primaryDelta ?? 0),
            onHorizontalDragEnd: _vertical ? null : (_) => _dragEnd(),
            onHorizontalDragCancel: _vertical ? null : _dragEnd,
            child: bar,
          ),
        ),
      );
      bar = FadeTransition(opacity: _fade, child: bar);
      children.add(
        _vertical
            ? Positioned(top: 3, bottom: 3, right: 2, width: t, child: bar)
            : Positioned(left: 3, right: 3, bottom: 2, height: t, child: bar),
      );
    }

    return MouseRegion(
      onEnter: (_) {
        _hoverArea = true;
        _show();
      },
      onExit: (_) {
        _hoverArea = false;
        if (!_dragging) _scheduleHide();
      },
      child: Listener(
        onPointerSignal: _pointerSignal,
        child: Stack(fit: StackFit.passthrough, children: children),
      ),
    );
  }
}

/// Places the thumb at the rect computed by the scroll area.
class _ThumbLayout extends SingleChildLayoutDelegate {
  _ThumbLayout(this.pulse, this.rect) : super(relayout: pulse);

  final _Pulse pulse;
  final Rect Function(Size track) rect;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final r = rect(constraints.biggest);
    return BoxConstraints.tight(
      Size(math.max(0, r.width), math.max(0, r.height)),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) => rect(size).topLeft;

  @override
  bool shouldRelayout(_ThumbLayout oldDelegate) => true;
}
