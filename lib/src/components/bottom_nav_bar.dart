import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_theme.dart';

/// Shape of a [RubberBottomNavBar].
enum RubberBottomNavStyle {
  /// A capsule of rubber floating above the bottom edge, with a margin all round.
  floating,

  /// A full-width slab docked to the bottom edge, rounded only at the top.
  docked,
}

/// When a [RubberBottomNavBar] shows the item labels.
enum RubberBottomNavLabels {
  /// Under every icon.
  always,

  /// Only under the selected icon. It springs in as the item is picked.
  selected,

  /// Never. The labels still name the items for screen readers.
  never,
}

/// One destination in a [RubberBottomNavBar].
@immutable
class RubberBottomNavItem<T> {
  const RubberBottomNavItem({
    required this.value,
    required this.icon,
    required this.label,
    this.activeIcon,
    this.badge,
    this.enabled = true,
    this.semanticLabel,
  });

  /// Identifies the destination.
  final T value;
  final Widget icon;

  /// Shown instead of [icon] while selected, e.g. a filled version.
  final Widget? activeIcon;
  final String label;

  /// Pinned to the icon's top-right corner: usually a `RubberBadge` or `RubberBadge.dot`.
  final Widget? badge;
  final bool enabled;

  /// Overrides [label] for screen readers.
  final String? semanticLabel;
}

/// A bar of destinations at the bottom of an app, made of rubber.
///
/// One rubber blob marks the selected destination and slides to the next one
/// like goo: its leading edge races ahead, the trailing edge lags, and it
/// wobbles into place. The picked icon hops out of the blob and squashes as it
/// lands, the bar dimples under your finger, and tapping the selected item
/// again splats the blob and calls [onReselect] (handy for scroll-to-top).
///
/// Give it an [action] (see [RubberBottomNavAction]) for a round button that
/// bulges up out of the middle of the bar.
///
/// ```dart
/// RubberBottomNavBar<String>(
///   value: _tab,
///   onChanged: (v) => setState(() => _tab = v),
///   items: const [
///     RubberBottomNavItem(value: 'home', icon: RubberIcon(RubberIcons.home), label: 'Home'),
///     RubberBottomNavItem(value: 'inbox', icon: RubberIcon(RubberIcons.inbox), label: 'Inbox'),
///   ],
/// )
/// ```
///
/// Keyboard: Tab reaches the selected item, ArrowLeft/ArrowRight, Home and
/// End move between items, and Enter or Space opens one.
class RubberBottomNavBar<T> extends StatefulWidget {
  const RubberBottomNavBar({
    super.key,
    required this.items,
    required this.value,
    this.onChanged,
    this.onReselect,
    this.style = RubberBottomNavStyle.floating,
    this.labels = RubberBottomNavLabels.always,
    this.action,
    this.color,
    this.indicatorColor,
    this.margin,
    this.safeArea = true,
    this.semanticLabel,
  });

  final List<RubberBottomNavItem<T>> items;

  /// The selected destination. A value that matches no item selects nothing.
  final T value;

  /// Called with the picked destination. Null disables the whole bar.
  final ValueChanged<T>? onChanged;

  /// Called when the already selected destination is tapped again.
  final ValueChanged<T>? onReselect;
  final RubberBottomNavStyle style;
  final RubberBottomNavLabels labels;

  /// A widget that sits in the middle of the bar and bulges up out of it,
  /// usually a [RubberBottomNavAction].
  final Widget? action;

  /// Rubber of the bar. Defaults to the theme's surface.
  final RubberColor? color;

  /// Rubber of the selection blob. Defaults to the theme's primary.
  final RubberColor? indicatorColor;

  /// Space around the bar. Defaults to a small margin for [RubberBottomNavStyle.floating]
  /// and none for [RubberBottomNavStyle.docked].
  final EdgeInsets? margin;

  /// Keep clear of the system's bottom inset (home indicator, gesture bar).
  final bool safeArea;
  final String? semanticLabel;

  @override
  State<RubberBottomNavBar<T>> createState() => _RubberBottomNavBarState<T>();
}

/// The round button that bulges up out of the middle of a [RubberBottomNavBar].
///
/// A ball of rubber: it squashes when pressed and bounces back.
class RubberBottomNavAction extends StatelessWidget {
  const RubberBottomNavAction({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.color,
    this.size = 58,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String semanticLabel;

  /// Defaults to the theme's primary.
  final RubberColor? color;

  /// Diameter of the ball.
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? RubberTheme.of(context).primary;
    return SizedBox.square(
      dimension: size,
      child: RubberPressable(
        onPressed: onPressed,
        color: c,
        circle: true,
        padding: EdgeInsets.zero,
        elevation: 1.8,
        semanticLabel: semanticLabel,
        child: Center(
          child: IconTheme.merge(
            data: IconThemeData(size: size * 0.42, color: c.on),
            child: icon,
          ),
        ),
      ),
    );
  }
}

/// Height of the blob behind the selected icon.
const double _pillHeight = 34;

/// The one gap between the blob and the bar's edges (top, bottom and sides).
const double _gap = 8;

/// Widest a destination gets; past this a floating bar shrinks to fit.
const double _maxCell = 104;

/// Room for the center action between the two halves.
const double _actionSlot = 72;

/// Wraps item values so they never collide with other indicator ids.
@immutable
class _NavId {
  const _NavId(this.value);
  final Object? value;

  @override
  bool operator ==(Object other) => other is _NavId && other.value == value;

  @override
  int get hashCode => Object.hash(_NavId, value);
}

class _NavStepIntent extends Intent {
  const _NavStepIntent(this.delta);
  final int delta;
}

class _NavEdgeIntent extends Intent {
  const _NavEdgeIntent({required this.last});
  final bool last;
}

class _RubberBottomNavBarState<T> extends State<RubberBottomNavBar<T>> {
  final RubberController _bar = RubberController();
  final RubberController _blob = RubberController();
  final GlobalKey _barKey = GlobalKey();
  final Map<T, FocusNode> _nodes = {};

  FocusNode _node(T value) => _nodes.putIfAbsent(
    value,
    () => FocusNode(debugLabel: 'RubberBottomNavItem($value)'),
  );

  @override
  void didUpdateWidget(RubberBottomNavBar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final live = widget.items.map((i) => i.value).toSet();
    final dead = _nodes.keys.where((k) => !live.contains(k)).toList();
    for (final k in dead) {
      _nodes.remove(k)?.dispose();
    }
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  bool get _enabled => widget.onChanged != null;

  void _select(RubberBottomNavItem<T> item) {
    if (!_enabled || !item.enabled) return;
    if (item.value == widget.value) {
      _blob.splat(0.7);
      widget.onReselect?.call(item.value);
      return;
    }
    widget.onChanged!(item.value);
  }

  /// Dimple the bar where the finger lands.
  void _poke(Offset global) {
    final box = _barKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    _bar.poke(box.globalToLocal(global), 0.55);
  }

  int get _focusedIndex {
    final items = widget.items;
    final focused = items.indexWhere((i) => _nodes[i.value]?.hasFocus ?? false);
    return focused >= 0
        ? focused
        : items.indexWhere((i) => i.value == widget.value);
  }

  void _step(int delta) {
    final items = widget.items;
    if (items.isEmpty || !_enabled) return;
    final from = math.max(0, _focusedIndex);
    for (var n = 1; n <= items.length; n++) {
      final j = (from + delta * n) % items.length;
      if (items[j].enabled) {
        _node(items[j].value).requestFocus();
        return;
      }
    }
  }

  void _edge(bool last) {
    if (!_enabled) return;
    final items = last ? widget.items.reversed : widget.items;
    for (final item in items) {
      if (item.enabled) {
        _node(item.value).requestFocus();
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final items = widget.items;
    final docked = widget.style == RubberBottomNavStyle.docked;
    final blobColor = widget.indicatorColor ?? theme.primary;
    final safe = widget.safeArea
        ? (MediaQuery.maybePaddingOf(context)?.bottom ?? 0.0)
        : 0.0;
    final current = items.where((i) => i.value == widget.value).firstOrNull;
    // Roving focus: only the selected item (or the first usable one) is a Tab stop.
    final roving = current != null && current.enabled
        ? current.value
        : items.where((i) => i.enabled).firstOrNull?.value;
    final hasAction = widget.action != null;
    final split = items.length ~/ 2;
    // The label line scales with the user's text size, so the row never clips it.
    final labelHeight = widget.labels == RubberBottomNavLabels.never
        ? 0.0
        : 3 +
              (MediaQuery.maybeTextScalerOf(context) ?? TextScaler.noScaling)
                      .scale(11.5) *
                  1.25;
    final rowHeight = (_pillHeight + labelHeight).ceilToDouble();
    // Corners run parallel to the blob's ends, so the gap stays even all round.
    const radius = _pillHeight / 2 + _gap;
    final trim = docked ? radius : 0.0;

    Widget layout(double available) {
      final n = math.max(1, items.length);
      final slot = hasAction ? _actionSlot : 0.0;
      final cell = math.min(_maxCell, math.max(0.0, available - slot) / n);
      final rowWidth = cell * n + slot;
      // The blob fills its cell minus the gap, so the outer ones sit exactly
      // one gap from the bar's ends, the same as from its top.
      final pillWidth = math.max(36.0, cell - 2 * _gap);
      final barWidth = docked ? available : rowWidth;

      final cells = <Widget>[];
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        if (hasAction && i == split) cells.add(SizedBox(width: slot));
        final node = _node(item.value)..skipTraversal = item.value != roving;
        cells.add(
          SizedBox(
            width: cell,
            child: _RubberBottomNavCell<T>(
              item: item,
              selected: item.value == widget.value,
              enabled: _enabled && item.enabled,
              focusNode: node,
              labels: widget.labels,
              pillWidth: pillWidth,
              activeInk: blobColor.on,
              onSelect: () => _select(item),
              onTapDown: _poke,
            ),
          ),
        );
      }
      if (hasAction && split >= items.length) cells.add(SizedBox(width: slot));

      Widget row = SizedBox(
        width: rowWidth,
        height: rowHeight,
        child: Row(children: cells),
      );
      row = RubberIndicator(
        active: current == null ? null : _NavId(current.value),
        controller: _blob,
        color: blobColor,
        circle: true,
        elevation: 0.8,
        child: row,
      );

      Widget bar = RubberBody(
        key: _barKey,
        controller: _bar,
        color: widget.color ?? theme.surface,
        borderRadius: radius,
        interactive: false,
        squishiness: 0.5,
        elevation: 1.5,
        padding: EdgeInsets.only(
          top: _gap,
          bottom: _gap + (docked ? safe + trim : 0),
        ),
        child: Center(heightFactor: 1, child: row),
      );
      // Docked: push the rounded bottom corners below the edge and cut them off.
      if (docked) bar = _TrimBottom(trim: trim, child: bar);
      bar = SizedBox(width: barWidth, child: bar);

      if (hasAction) {
        const overhang = 22.0;
        final x = (barWidth - rowWidth) / 2 + cell * split + slot / 2;
        bar = Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: overhang),
              child: bar,
            ),
            Positioned(
              left: x - slot / 2,
              width: slot,
              top: 0,
              child: Align(
                alignment: Alignment.topCenter,
                child: widget.action,
              ),
            ),
          ],
        );
      }
      return Center(heightFactor: 1, child: bar);
    }

    Widget bar = LayoutBuilder(
      builder: (context, constraints) => layout(
        constraints.hasBoundedWidth
            ? constraints.maxWidth
            : items.length * _maxCell + (hasAction ? _actionSlot : 0),
      ),
    );

    bar = Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowLeft): _NavStepIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowRight): _NavStepIntent(1),
        SingleActivator(LogicalKeyboardKey.home): _NavEdgeIntent(last: false),
        SingleActivator(LogicalKeyboardKey.end): _NavEdgeIntent(last: true),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _NavStepIntent: CallbackAction<_NavStepIntent>(
            onInvoke: (i) {
              _step(
                Directionality.maybeOf(context) == TextDirection.rtl
                    ? -i.delta
                    : i.delta,
              );
              return null;
            },
          ),
          _NavEdgeIntent: CallbackAction<_NavEdgeIntent>(
            onInvoke: (i) {
              _edge(i.last);
              return null;
            },
          ),
        },
        child: bar,
      ),
    );

    final margin =
        widget.margin ??
        (docked ? EdgeInsets.zero : const EdgeInsets.fromLTRB(14, 0, 14, 12));
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: Padding(
        padding: margin.copyWith(bottom: margin.bottom + (docked ? 0 : safe)),
        child: bar,
      ),
    );
  }
}

class _RubberBottomNavCell<T> extends StatefulWidget {
  const _RubberBottomNavCell({
    required this.item,
    required this.selected,
    required this.enabled,
    required this.focusNode,
    required this.labels,
    required this.pillWidth,
    required this.activeInk,
    required this.onSelect,
    required this.onTapDown,
  });

  final RubberBottomNavItem<T> item;
  final bool selected;
  final bool enabled;
  final FocusNode focusNode;
  final RubberBottomNavLabels labels;
  final double pillWidth;
  final Color activeInk;
  final VoidCallback onSelect;
  final ValueChanged<Offset> onTapDown;

  @override
  State<_RubberBottomNavCell<T>> createState() =>
      _RubberBottomNavCellState<T>();
}

class _RubberBottomNavCellState<T> extends State<_RubberBottomNavCell<T>>
    with TickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  late final AnimationController _label = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    reverseDuration: const Duration(milliseconds: 180),
    value: widget.selected ? 1 : 0,
  );
  late final Animation<double> _labelCurve = CurvedAnimation(
    parent: _label,
    curve: const ElasticOutCurve(0.55),
    reverseCurve: Curves.easeInCubic,
  );
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didUpdateWidget(_RubberBottomNavCell<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    if (_still) {
      _label.value = widget.selected ? 1 : 0;
      return;
    }
    if (widget.selected) {
      _label.forward();
      _hop.forward(from: 0);
    } else {
      _label.reverse();
    }
  }

  @override
  void dispose() {
    _hop.dispose();
    _label.dispose();
    super.dispose();
  }

  void _activate() {
    if (!widget.enabled) return;
    if (widget.selected && !_still) _hop.forward(from: 0);
    widget.onSelect();
  }

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final item = widget.item;
    final selected = widget.selected;
    final enabled = widget.enabled;
    // Text inside the bar's RubberBody already defaults to the bar rubber's ink.
    final base = DefaultTextStyle.of(context).style.color ?? theme.foreground;
    final muted = base.withValues(alpha: 0.62);
    final iconInk = selected
        ? widget.activeInk
        : (_hovered && enabled ? base : muted);
    final labelInk = selected ? base : (_hovered && enabled ? base : muted);

    Widget icon = IconTheme.merge(
      data: IconThemeData(size: 22, color: iconInk),
      child: selected ? (item.activeIcon ?? item.icon) : item.icon,
    );
    // The picked icon hops out of the blob and squashes as it lands.
    icon = AnimatedBuilder(
      animation: _hop,
      child: icon,
      builder: (context, child) {
        if (!_hop.isAnimating) return child!;
        final t = _hop.value;
        final s = 0.26 * math.exp(-5 * t) * math.cos(2 * math.pi * 2.3 * t);
        final y = -16 * math.exp(-6 * t) * math.sin(2 * math.pi * 1.6 * t);
        return Transform.translate(
          offset: Offset(0, y),
          child: Transform.scale(
            scaleX: 1 + s,
            scaleY: 1 - s,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
    );

    Widget pill = SizedBox(
      width: widget.pillWidth,
      height: _pillHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(child: icon),
          if (item.badge != null)
            Positioned(
              left: widget.pillWidth / 2 + 4,
              top: 1,
              child: item.badge!,
            ),
        ],
      ),
    );
    pill = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _hovered && enabled && !selected ? 1 : 0),
      duration: const Duration(milliseconds: 150),
      child: pill,
      builder: (context, hover, child) => CustomPaint(
        painter: _PillPainter(
          hover: hover,
          focused: _focused,
          ink: base,
          ring: theme.focusRing,
        ),
        child: child,
      ),
    );
    pill = RubberIndicatorTarget(id: _NavId(item.value), child: pill);

    final children = <Widget>[pill];
    if (widget.labels != RubberBottomNavLabels.never) {
      Widget label = Padding(
        padding: const EdgeInsets.only(top: 3),
        child: ExcludeSemantics(
          child: Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textStyle.copyWith(
              fontSize: 11.5,
              height: 1.25,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: labelInk,
            ),
          ),
        ),
      );
      if (widget.labels == RubberBottomNavLabels.selected) {
        label = AnimatedBuilder(
          animation: _labelCurve,
          child: label,
          builder: (context, child) {
            final v = _labelCurve.value;
            if (v <= 0.001) return const SizedBox.shrink();
            // The spring overshoots: keep that in the transform, never in the
            // layout, so the label can't poke out of the fixed-height row.
            return Align(
              alignment: Alignment.topCenter,
              heightFactor: v.clamp(0.0, 1.0),
              child: RubberFade(
                opacity: v.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 6 * (1 - v)),
                  child: child,
                ),
              ),
            );
          },
        );
      }
      children.add(label);
    }

    Widget cell = Center(
      child: AnimatedScale(
        scale: _pressed ? 0.86 : 1,
        duration: Duration(milliseconds: _pressed ? 90 : 520),
        curve: _pressed ? Curves.easeOut : Curves.elasticOut,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );

    return MergeSemantics(
      child: Semantics(
        container: true,
        button: true,
        selected: selected,
        enabled: enabled,
        inMutuallyExclusiveGroup: true,
        label: item.semanticLabel ?? item.label,
        child: FocusableActionDetector(
          focusNode: widget.focusNode,
          enabled: enabled,
          mouseCursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.forbidden,
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          onShowHoverHighlight: (v) => setState(() => _hovered = v),
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _activate();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: enabled
                ? (d) {
                    _setPressed(true);
                    widget.onTapDown(d.globalPosition);
                  }
                : null,
            onTapUp: enabled ? (_) => _setPressed(false) : null,
            onTapCancel: enabled ? () => _setPressed(false) : null,
            onTap: enabled ? _activate : null,
            child: RubberFade(opacity: enabled ? 1 : 0.45, child: cell),
          ),
        ),
      ),
    );
  }
}

/// A faint hover well and the keyboard focus ring around an item's icon.
class _PillPainter extends CustomPainter {
  const _PillPainter({
    required this.hover,
    required this.focused,
    required this.ink,
    required this.ring,
  });

  final double hover;
  final bool focused;
  final Color ink;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    if (hover > 0.001) {
      canvas.drawRRect(r, Paint()..color = ink.withValues(alpha: 0.08 * hover));
    }
    if (focused) {
      canvas.drawRRect(
        r.inflate(2.5),
        Paint()
          ..color = ring.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
  }

  @override
  bool shouldRepaint(_PillPainter old) =>
      old.hover != hover ||
      old.focused != focused ||
      old.ink != ink ||
      old.ring != ring;
}

/// Lays its child out [trim] taller than itself and cuts off the overflow at
/// the bottom (only the bottom: glows above and at the sides still show).
class _TrimBottom extends SingleChildRenderObjectWidget {
  const _TrimBottom({required this.trim, super.child});

  final double trim;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTrimBottom(trim);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTrimBottom renderObject,
  ) => renderObject.trim = trim;
}

class _RenderTrimBottom extends RenderProxyBox {
  _RenderTrimBottom(this._trim);

  double _trim;
  set trim(double value) {
    if (value == _trim) return;
    _trim = value;
    markNeedsLayout();
  }

  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();

  BoxConstraints _inner(BoxConstraints c) => BoxConstraints(
    minWidth: c.minWidth,
    maxWidth: c.maxWidth,
    minHeight: c.minHeight + _trim,
    maxHeight: c.maxHeight + _trim,
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final s = child.getDryLayout(_inner(constraints));
    return constraints.constrain(Size(s.width, math.max(0, s.height - _trim)));
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_inner(constraints), parentUsesSize: true);
    size = constraints.constrain(
      Size(child.size.width, math.max(0, child.size.height - _trim)),
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      math.max(0, super.computeMinIntrinsicHeight(width) - _trim);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.max(0, super.computeMaxIntrinsicHeight(width) - _trim);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    const far = 10000.0;
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTRB(-far, -far, size.width + far, size.height),
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
