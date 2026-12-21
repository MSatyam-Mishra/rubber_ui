import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// A pane of a [RubberResizablePanelGroup].
///
/// Sizes are fractions of the space the group's panels share (the handles
/// take a few pixels of their own): `defaultSize: 0.25` is a quarter.
class RubberResizablePanel extends StatelessWidget {
  const RubberResizablePanel({
    super.key,
    required this.child,
    this.defaultSize,
    this.minSize = 0,
    this.maxSize = 1,
  }) : assert(minSize >= 0 && maxSize <= 1 && minSize <= maxSize),
       assert(defaultSize == null || (defaultSize >= 0 && defaultSize <= 1));

  final Widget child;

  /// Initial size as a fraction (0..1). Panels without one share what is
  /// left equally.
  final double? defaultSize;

  /// Smallest fraction the panel can be dragged to.
  final double minSize;

  /// Largest fraction the panel can be dragged to.
  final double maxSize;

  @override
  Widget build(BuildContext context) => child;
}

/// A draggable divider between two [RubberResizablePanel]s.
///
/// Drag it (or focus it and use the arrow keys, Home and End) to move space
/// from one neighbour to the other. Past a panel's limit it resists like a
/// rubber band and springs back with a wobble when released.
class RubberResizableHandle extends StatelessWidget {
  const RubberResizableHandle({
    super.key,
    this.withHandle = false,
    this.semanticLabel,
  });

  /// Show a rubber grip pill in the middle; it stretches while dragged.
  final bool withHandle;

  /// Accessibility label. Defaults to "Resize panels".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_HandleScope>();
    if (scope == null) return const SizedBox.shrink();
    return _HandleView(
      scope: scope,
      withHandle: withHandle,
      semanticLabel: semanticLabel,
    );
  }
}

/// Panels separated by draggable handles, side by side or stacked.
///
/// ```dart
/// SizedBox(
///   height: 200,
///   child: RubberResizablePanelGroup(
///     children: const [
///       RubberResizablePanel(defaultSize: 0.5, child: Text('One')),
///       RubberResizableHandle(withHandle: true),
///       RubberResizablePanel(defaultSize: 0.5, minSize: 0.2, child: Text('Two')),
///     ],
///   ),
/// )
/// ```
///
/// The group fills the space it is given, so give it a bounded size. Groups
/// can be nested inside panels.
class RubberResizablePanelGroup extends StatefulWidget {
  const RubberResizablePanelGroup({
    super.key,
    required this.children,
    this.direction = Axis.horizontal,
    this.onLayout,
  });

  /// [RubberResizablePanel]s with [RubberResizableHandle]s between them.
  final List<Widget> children;

  /// [Axis.horizontal] puts the panels side by side.
  final Axis direction;

  /// Called with every panel's size (fractions) when a resize settles.
  final ValueChanged<List<double>>? onLayout;

  @override
  State<RubberResizablePanelGroup> createState() =>
      _RubberResizablePanelGroupState();
}

class _Pulse extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _RubberResizablePanelGroupState extends State<RubberResizablePanelGroup>
    with SingleTickerProviderStateMixin {
  static const double _handleExtent = 14;
  static const SpringDescription _spring = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 15,
  );

  final _Pulse _pulse = _Pulse();
  late final AnimationController _anim =
      AnimationController.unbounded(vsync: this)
        ..addListener(_springTick)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _settled();
        });

  List<double> _sizes = const [];
  double _available = 0;

  // Handle -> (panel before, panel after).
  List<(int, int)> _pairs = const [];

  int? _springHandle;
  double _springPair = 0;
  double _springTarget = 0;

  int? _dragHandle;
  double _dragStart = 0;
  double _dragAccum = 0;

  List<RubberResizablePanel> get _panels =>
      widget.children.whereType<RubberResizablePanel>().toList();

  @override
  void initState() {
    super.initState();
    _sizes = _initialSizes();
  }

  @override
  void didUpdateWidget(RubberResizablePanelGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.children.whereType<RubberResizablePanel>().length !=
        _panels.length) {
      _anim.stop();
      _springHandle = null;
      _dragHandle = null;
      _sizes = _initialSizes();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    _pulse.dispose();
    super.dispose();
  }

  List<double> _initialSizes() {
    final panels = _panels;
    if (panels.isEmpty) return const [];
    final given = panels.fold<double>(0, (a, p) => a + (p.defaultSize ?? 0));
    final open = panels.where((p) => p.defaultSize == null).length;
    final share = open == 0 ? 0.0 : math.max(0.0, 1 - given) / open;
    var sizes = [for (final p in panels) p.defaultSize ?? share];
    var total = sizes.fold<double>(0, (a, b) => a + b);
    if (total <= 0) sizes = List.filled(panels.length, 1 / panels.length);
    total = sizes.fold<double>(0, (a, b) => a + b);
    sizes = [
      for (var i = 0; i < sizes.length; i++)
        (sizes[i] / total).clamp(panels[i].minSize, panels[i].maxSize),
    ];
    total = sizes.fold<double>(0, (a, b) => a + b);
    return [for (final s in sizes) s / total];
  }

  /// Allowed range of the first panel of a handle's pair.
  (double, double) _limits(int handle, double pair) {
    final panels = _panels;
    final (a, b) = _pairs[handle];
    final lo = math.max(panels[a].minSize, pair - panels[b].maxSize);
    final hi = math.min(panels[a].maxSize, pair - panels[b].minSize);
    return lo <= hi ? (lo, hi) : ((lo + hi) / 2, (lo + hi) / 2);
  }

  static double _rubber(double x, double dim) =>
      (1 - 1 / (x * 0.55 / dim + 1)) * dim;

  void _setFirst(int handle, double pair, double value) {
    final (a, b) = _pairs[handle];
    final v = value.clamp(0.0, pair);
    _sizes[a] = v;
    _sizes[b] = pair - v;
    _pulse.ping();
  }

  void _settled() {
    _springHandle = null;
    if (mounted) setState(() {});
    widget.onLayout?.call(List<double>.unmodifiable(_sizes));
  }

  void _springTo(int handle, double target, double velocity) {
    final (a, b) = _pairs[handle];
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _setFirst(handle, _sizes[a] + _sizes[b], target);
      _settled();
      return;
    }
    _springHandle = handle;
    _springPair = _sizes[a] + _sizes[b];
    _springTarget = target;
    _anim.value = _sizes[a];
    _anim.animateWith(
      SpringSimulation(_spring, _sizes[a], target, velocity, snapToEnd: true),
    );
  }

  void _springTick() {
    final h = _springHandle;
    if (h == null || h >= _pairs.length) return;
    _setFirst(h, _springPair, _anim.value);
  }

  void _onDragStart(int handle) {
    if (handle >= _pairs.length) return;
    _anim.stop();
    _springHandle = null;
    _dragHandle = handle;
    _dragStart = _sizes[_pairs[handle].$1];
    _dragAccum = 0;
  }

  void _onDragUpdate(int handle, double deltaPx) {
    if (_dragHandle != handle || _available <= 0) return;
    final (a, b) = _pairs[handle];
    final pair = _sizes[a] + _sizes[b];
    _dragAccum += deltaPx / _available;
    final (lo, hi) = _limits(handle, pair);
    final desired = _dragStart + _dragAccum;
    final clamped = desired.clamp(lo, hi);
    final over = desired - clamped;
    // Past a limit the panel resists like a rubber band.
    _setFirst(handle, pair, clamped + over.sign * _rubber(over.abs(), 0.12));
  }

  void _onDragEnd(int handle, double velocityPx) {
    if (_dragHandle != handle) return;
    _dragHandle = null;
    final (a, b) = _pairs[handle];
    final pair = _sizes[a] + _sizes[b];
    final (lo, hi) = _limits(handle, pair);
    final current = _sizes[a];
    final target = current.clamp(lo, hi);
    if ((target - current).abs() > 1e-4) {
      final v = _available > 0 ? velocityPx / _available : 0.0;
      _springTo(handle, target, v * 0.25);
    } else {
      _settled();
    }
  }

  void _nudge(int handle, double delta) {
    if (handle >= _pairs.length) return;
    final (a, b) = _pairs[handle];
    final pair = _springHandle == handle ? _springPair : _sizes[a] + _sizes[b];
    final base = _springHandle == handle && _anim.isAnimating
        ? _springTarget
        : _sizes[a];
    final (lo, hi) = _limits(handle, pair);
    final target = (base + delta).clamp(lo, hi);
    // At a limit the push still bulges the panel a little before it springs back.
    _springTo(handle, target, delta.sign * (target == base ? 1.4 : 0.6));
  }

  void _edge(int handle, bool max) {
    if (handle >= _pairs.length) return;
    final (a, b) = _pairs[handle];
    final pair = _sizes[a] + _sizes[b];
    final (lo, hi) = _limits(handle, pair);
    _springTo(handle, max ? hi : lo, 0);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.children.every(
        (c) => c is RubberResizablePanel || c is RubberResizableHandle,
      ),
      'RubberResizablePanelGroup children must be RubberResizablePanel or RubberResizableHandle widgets.',
    );
    final panels = _panels;
    if (_sizes.length != panels.length) _sizes = _initialSizes();

    final children = <Widget>[];
    final order = <Object>[];
    final pairs = <(int, int)>[];
    var panelIndex = 0;
    for (final child in widget.children) {
      if (child is RubberResizablePanel) {
        final id = _PanelId(panelIndex);
        order.add(id);
        children.add(
          LayoutId(
            id: id,
            child: ClipRect(clipper: const _PanelClip(), child: child),
          ),
        );
        panelIndex++;
      } else if (child is RubberResizableHandle) {
        final id = _HandleId(pairs.length);
        final before = panelIndex - 1;
        final usable = before >= 0 && panelIndex < panels.length;
        if (usable) pairs.add((before, panelIndex));
        order.add(id);
        children.add(
          LayoutId(
            id: id,
            child: _HandleScope(
              group: this,
              axis: widget.direction,
              index: usable ? pairs.length - 1 : -1,
              value: usable ? _sizes[before] : 0,
              child: child,
            ),
          ),
        );
      }
    }
    _pairs = pairs;

    return CustomMultiChildLayout(
      delegate: _GroupLayout(
        pulse: _pulse,
        axis: widget.direction,
        order: order,
        sizes: () => _sizes,
        handleExtent: _handleExtent,
        onAvailable: (v) => _available = v,
      ),
      children: children,
    );
  }
}

/// Clips a panel's overflow, but leaves a little room around it so the
/// shadows and glow of rubber inside are not cut off at the edge.
class _PanelClip extends CustomClipper<Rect> {
  const _PanelClip();

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(6);

  @override
  bool shouldReclip(_PanelClip oldClipper) => false;
}

@immutable
class _PanelId {
  const _PanelId(this.index);
  final int index;

  @override
  bool operator ==(Object other) => other is _PanelId && other.index == index;

  @override
  int get hashCode => Object.hash(_PanelId, index);
}

@immutable
class _HandleId {
  const _HandleId(this.index);
  final int index;

  @override
  bool operator ==(Object other) => other is _HandleId && other.index == index;

  @override
  int get hashCode => Object.hash(_HandleId, index);
}

class _GroupLayout extends MultiChildLayoutDelegate {
  _GroupLayout({
    required _Pulse pulse,
    required this.axis,
    required this.order,
    required this.sizes,
    required this.handleExtent,
    required this.onAvailable,
  }) : super(relayout: pulse);

  final Axis axis;
  final List<Object> order;
  final List<double> Function() sizes;
  final double handleExtent;
  final ValueChanged<double> onAvailable;

  bool get _horizontal => axis == Axis.horizontal;

  @override
  Size getSize(BoxConstraints constraints) => Size(
    constraints.hasBoundedWidth ? constraints.maxWidth : 400,
    constraints.hasBoundedHeight ? constraints.maxHeight : 240,
  );

  @override
  void performLayout(Size size) {
    final main = _horizontal ? size.width : size.height;
    final cross = _horizontal ? size.height : size.width;
    final handles = order.whereType<_HandleId>().length;
    final available = math.max(0.0, main - handles * handleExtent);
    onAvailable(available);
    final s = sizes();
    var pos = 0.0;
    for (final id in order) {
      final extent = id is _PanelId
          ? math.max(0.0, (id.index < s.length ? s[id.index] : 0) * available)
          : handleExtent;
      layoutChild(
        id,
        BoxConstraints.tight(
          _horizontal ? Size(extent, cross) : Size(cross, extent),
        ),
      );
      positionChild(id, _horizontal ? Offset(pos, 0) : Offset(0, pos));
      pos += extent;
    }
  }

  @override
  bool shouldRelayout(_GroupLayout oldDelegate) =>
      oldDelegate.axis != axis ||
      oldDelegate.handleExtent != handleExtent ||
      oldDelegate.order.length != order.length;
}

class _HandleScope extends InheritedWidget {
  const _HandleScope({
    required this.group,
    required this.axis,
    required this.index,
    required this.value,
    required super.child,
  });

  final _RubberResizablePanelGroupState group;
  final Axis axis;

  /// Index of the handle's pair, or -1 when it has no panel on one side.
  final int index;

  /// Size of the panel before the handle (for semantics).
  final double value;

  @override
  bool updateShouldNotify(_HandleScope oldWidget) =>
      oldWidget.group != group ||
      oldWidget.axis != axis ||
      oldWidget.index != index ||
      oldWidget.value != value;
}

class _NudgeIntent extends Intent {
  const _NudgeIntent(this.delta);
  final double delta;
}

class _EdgeIntent extends Intent {
  const _EdgeIntent({required this.max});
  final bool max;
}

class _HandleView extends StatefulWidget {
  const _HandleView({
    required this.scope,
    required this.withHandle,
    this.semanticLabel,
  });

  final _HandleScope scope;
  final bool withHandle;
  final String? semanticLabel;

  @override
  State<_HandleView> createState() => _HandleViewState();
}

class _HandleViewState extends State<_HandleView> {
  final RubberController _pill = RubberController();
  bool _hovered = false;
  bool _focused = false;
  bool _dragging = false;

  static const double _step = 0.05;

  _RubberResizablePanelGroupState get _group => widget.scope.group;
  int get _index => widget.scope.index;
  bool get _enabled => _index >= 0;

  void _start() {
    _group._onDragStart(_index);
    setState(() => _dragging = true);
  }

  void _update(double delta) => _group._onDragUpdate(_index, delta);

  void _end(double velocity) {
    _group._onDragEnd(_index, velocity);
    setState(() => _dragging = false);
    _pill.jiggle(0.7);
  }

  void _nudge(double delta) {
    _group._nudge(_index, delta);
    _pill.jiggle(0.4);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final horizontal = widget.scope.axis == Axis.horizontal;
    final active = _hovered || _dragging || _focused;

    Widget visual = CustomPaint(
      painter: _HandleGroovePainter(
        horizontal: horizontal,
        active: active,
        shade: theme.glow
            ? const Color(0xB3000000)
            : theme.surface.deep.withValues(alpha: 0.3),
        light: theme.glow
            ? theme.surface.rim.withValues(alpha: 0.14)
            : const Color(0xE6FFFFFF),
        glow: theme.focusRing,
      ),
      child: const SizedBox.expand(),
    );

    if (widget.withHandle) {
      final pill = TweenAnimationBuilder<double>(
        tween: Tween<double>(end: _dragging ? 1 : 0),
        duration: const Duration(milliseconds: 560),
        curve: Curves.elasticOut,
        builder: (context, v, child) {
          // Stretches along the handle while dragged, thinning a little.
          final length = math.max(16.0, 28 + 18 * v);
          final thick = (12 - 1.5 * v).clamp(9.0, 13.0);
          return SizedBox(
            width: horizontal ? thick : length,
            height: horizontal ? length : thick,
            child: child,
          );
        },
        child: RubberBody(
          controller: _pill,
          circle: true,
          color: theme.secondary,
          texture: RubberTexture.none,
          elevation: 0.8,
          focused: _focused,
          squishiness: 0.8,
          child: Center(
            child: RubberIcon(
              horizontal
                  ? RubberIcons.gripVertical
                  : RubberIcons.gripHorizontal,
              size: 9,
              strokeWidth: 1.7,
            ),
          ),
        ),
      );
      visual = Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: visual),
          OverflowBox(maxWidth: 60, maxHeight: 60, child: pill),
        ],
      );
    }

    final pct = (widget.scope.value * 100).round();
    return Semantics(
      slider: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? 'Resize panels',
      value: '$pct%',
      increasedValue: '${math.min(100, pct + 5)}%',
      decreasedValue: '${math.max(0, pct - 5)}%',
      onIncrease: _enabled ? () => _nudge(_step) : null,
      onDecrease: _enabled ? () => _nudge(-_step) : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? (horizontal
                  ? SystemMouseCursors.resizeColumn
                  : SystemMouseCursors.resizeRow)
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        shortcuts: <ShortcutActivator, Intent>{
          SingleActivator(
            horizontal
                ? LogicalKeyboardKey.arrowLeft
                : LogicalKeyboardKey.arrowUp,
          ): const _NudgeIntent(
            -_step,
          ),
          SingleActivator(
            horizontal
                ? LogicalKeyboardKey.arrowRight
                : LogicalKeyboardKey.arrowDown,
          ): const _NudgeIntent(
            _step,
          ),
          const SingleActivator(LogicalKeyboardKey.home): const _EdgeIntent(
            max: false,
          ),
          const SingleActivator(LogicalKeyboardKey.end): const _EdgeIntent(
            max: true,
          ),
        },
        actions: <Type, Action<Intent>>{
          _NudgeIntent: CallbackAction<_NudgeIntent>(
            onInvoke: (i) {
              _nudge(i.delta);
              return null;
            },
          ),
          _EdgeIntent: CallbackAction<_EdgeIntent>(
            onInvoke: (i) {
              _group._edge(_index, i.max);
              _pill.jiggle(0.4);
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: horizontal && _enabled
              ? (_) => _start()
              : null,
          onHorizontalDragUpdate: horizontal && _enabled
              ? (d) => _update(d.primaryDelta ?? 0)
              : null,
          onHorizontalDragEnd: horizontal && _enabled
              ? (d) => _end(d.primaryVelocity ?? 0)
              : null,
          onHorizontalDragCancel: horizontal && _enabled ? () => _end(0) : null,
          onVerticalDragStart: !horizontal && _enabled ? (_) => _start() : null,
          onVerticalDragUpdate: !horizontal && _enabled
              ? (d) => _update(d.primaryDelta ?? 0)
              : null,
          onVerticalDragEnd: !horizontal && _enabled
              ? (d) => _end(d.primaryVelocity ?? 0)
              : null,
          onVerticalDragCancel: !horizontal && _enabled ? () => _end(0) : null,
          child: visual,
        ),
      ),
    );
  }
}

/// The embossed groove of a handle; glows while hovered, focused or dragged.
class _HandleGroovePainter extends CustomPainter {
  _HandleGroovePainter({
    required this.horizontal,
    required this.active,
    required this.shade,
    required this.light,
    required this.glow,
  });

  final bool horizontal;
  final bool active;
  final Color shade;
  final Color light;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = horizontal ? size.width / 2 : size.height / 2;
    final length = horizontal ? size.height : size.width;
    Offset at(double along, double across) =>
        horizontal ? Offset(mid + across, along) : Offset(along, mid + across);
    if (active) {
      canvas.drawLine(
        at(0, 0.4),
        at(length, 0.4),
        Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = glow.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
    }
    canvas.drawLine(
      at(0, -0.4),
      at(length, -0.4),
      Paint()
        ..strokeWidth = 1.6
        ..color = active ? glow : shade,
    );
    canvas.drawLine(
      at(0, 1.3),
      at(length, 1.3),
      Paint()
        ..strokeWidth = 1.1
        ..color = light,
    );
  }

  @override
  bool shouldRepaint(_HandleGroovePainter old) =>
      old.horizontal != horizontal ||
      old.active != active ||
      old.shade != shade ||
      old.light != light ||
      old.glow != glow;
}
