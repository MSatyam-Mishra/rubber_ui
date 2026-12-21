import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// Look of the tab list of a [RubberTabs].
enum RubberTabsVariant {
  /// Tabs sit in an inset rubber well; the active one is a raised blob.
  pill,

  /// Plain tabs on a groove; the active one has a short rubber bar under it.
  line,
}

/// One tab of a [RubberTabs].
@immutable
class RubberTabsItem<T> {
  const RubberTabsItem({
    required this.value,
    required this.label,
    this.icon,
    this.content,
    this.enabled = true,
    this.semanticLabel,
  });

  /// Identifies the tab.
  final T value;
  final Widget label;

  /// Optional icon before the label.
  final Widget? icon;

  /// Shown under the tab list while this tab is active.
  final Widget? content;
  final bool enabled;
  final String? semanticLabel;
}

/// A set of layered sections of content, shown one at a time.
///
/// The tab list is an inset rubber well with a single blob that slides to
/// the active tab: its leading edge races ahead, the trailing edge lags and
/// it wobbles into place. The content below switches with a small rubber
/// settle (it fades in slightly squashed and springs back).
///
/// Uncontrolled with [initialValue], or controlled with [value] +
/// [onChanged]. Arrow keys move between tabs (and activate them), Home and
/// End jump to the first and last tab.
class RubberTabs<T> extends StatefulWidget {
  const RubberTabs({
    super.key,
    required this.items,
    this.value,
    this.initialValue,
    this.onChanged,
    this.variant = RubberTabsVariant.pill,
    this.expand = false,
    this.contentGap = 16,
    this.color,
  });

  final List<RubberTabsItem<T>> items;

  /// The active tab (controlled mode). When non-null, [onChanged] must update it.
  final T? value;

  /// The tab active at start (uncontrolled mode). Defaults to the first
  /// enabled tab.
  final T? initialValue;

  /// Called when the user activates another tab.
  final ValueChanged<T>? onChanged;
  final RubberTabsVariant variant;

  /// Stretch the tab list to the available width and share it equally.
  final bool expand;

  /// Space between the tab list and the content.
  final double contentGap;

  /// Rubber of the active-tab blob. Defaults to the theme's primary.
  final RubberColor? color;

  @override
  State<RubberTabs<T>> createState() => _RubberTabsState<T>();
}

class _TabsStepIntent extends Intent {
  const _TabsStepIntent(this.delta);
  final int delta;
}

class _TabsEdgeIntent extends Intent {
  const _TabsEdgeIntent({required this.last});
  final bool last;
}

class _RubberTabsState<T> extends State<RubberTabs<T>> {
  late T? _internal = widget.initialValue ?? _firstEnabled;
  final Map<T, FocusNode> _nodes = {};
  final RubberController _blob = RubberController();

  T? get _firstEnabled {
    for (final item in widget.items) {
      if (item.enabled) return item.value;
    }
    return widget.items.isEmpty ? null : widget.items.first.value;
  }

  T? get _current => widget.value ?? _internal;

  FocusNode _node(T value) => _nodes.putIfAbsent(
    value,
    () => FocusNode(debugLabel: 'RubberTab $value'),
  );

  @override
  void didUpdateWidget(RubberTabs<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final values = widget.items.map((i) => i.value).toSet();
    _nodes.removeWhere((value, node) {
      if (values.contains(value)) return false;
      node.dispose();
      return true;
    });
    // Changed from outside (not by a tap here): wobble the blob too.
    if (oldWidget.value != widget.value &&
        widget.value != null &&
        widget.value != _requested) {
      _blob.jiggle(0.45);
    }
    _requested = null;
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  /// The value last asked for through [RubberTabs.onChanged].
  T? _requested;

  void _select(T value) {
    if (value == _current) return;
    _blob.jiggle(0.45);
    _requested = value;
    if (widget.value == null) setState(() => _internal = value);
    widget.onChanged?.call(value);
  }

  void _activate(RubberTabsItem<T> item) {
    _select(item.value);
    final node = _node(item.value)..requestFocus();
    // Bring the tab into view when the list scrolls.
    final tabContext = node.context;
    final scrollable = tabContext == null
        ? null
        : Scrollable.maybeOf(tabContext, axis: Axis.horizontal);
    final box = tabContext?.findRenderObject();
    if (scrollable != null && box != null && box.attached) {
      scrollable.position.ensureVisible(
        box,
        alignment: 0.5,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  int get _focusedIndex {
    final items = widget.items;
    final focused = items.indexWhere((i) => _nodes[i.value]?.hasFocus ?? false);
    return focused >= 0
        ? focused
        : items.indexWhere((i) => i.value == _current);
  }

  void _step(int delta) {
    final items = widget.items;
    if (items.isEmpty) return;
    final from = math.max(0, _focusedIndex);
    for (var n = 1; n <= items.length; n++) {
      final j = (from + delta * n) % items.length;
      if (items[j].enabled) {
        _activate(items[j]);
        return;
      }
    }
  }

  void _edge(bool last) {
    final items = last ? widget.items.reversed : widget.items;
    for (final item in items) {
      if (item.enabled) {
        _activate(item);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.color ?? theme.primary;
    final current = _current;
    final line = widget.variant == RubberTabsVariant.line;
    final currentItem = widget.items
        .where((i) => i.value == current)
        .firstOrNull;
    // Roving focus: only the active tab is a Tab stop (or the first enabled
    // one when the active tab is unusable).
    final rovingValue = currentItem != null && currentItem.enabled
        ? current
        : _firstEnabled;

    final tabs = <Widget>[];
    for (final item in widget.items) {
      final node = _node(item.value)..skipTraversal = item.value != rovingValue;
      Widget tab = _RubberTab(
        item: item,
        selected: item.value == current,
        focusNode: node,
        line: line,
        activeInk: color.on,
        onSelect: () => _activate(item),
      );
      if (!line) {
        tab = RubberIndicatorTarget(id: _TabId(item.value), child: tab);
      }
      tabs.add(widget.expand ? Expanded(child: tab) : tab);
    }

    Widget list = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      children: tabs,
    );
    final active = currentItem == null ? null : _TabId(current);
    if (line) {
      list = RubberIndicator(
        active: active,
        controller: _blob,
        color: color,
        circle: true,
        elevation: 0.7,
        stiffness: 300,
        child: CustomPaint(painter: _BaselinePainter(theme), child: list),
      );
    } else {
      list = RubberBody(
        inset: true,
        texture: RubberTexture.none,
        elevation: 0,
        squishiness: 0.35,
        borderRadius: theme.radius,
        padding: const EdgeInsets.all(4),
        child: RubberIndicator(
          active: active,
          controller: _blob,
          color: color,
          borderRadius: math.max(4, theme.radius - 4),
          elevation: 0.8,
          child: list,
        ),
      );
    }

    list = Semantics(
      role: SemanticsRole.tabBar,
      container: true,
      explicitChildNodes: true,
      child: list,
    );
    if (!widget.expand) {
      // Too many tabs for the width: let the list scroll sideways.
      final inner = list;
      list = LayoutBuilder(
        builder: (context, constraints) {
          if (!constraints.hasBoundedWidth) return inner;
          return ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(scrollbars: false),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: inner,
            ),
          );
        },
      );
    }

    list = Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowLeft): _TabsStepIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowRight): _TabsStepIntent(1),
        SingleActivator(LogicalKeyboardKey.home): _TabsEdgeIntent(last: false),
        SingleActivator(LogicalKeyboardKey.end): _TabsEdgeIntent(last: true),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _TabsStepIntent: CallbackAction<_TabsStepIntent>(
            onInvoke: (i) {
              _step(i.delta);
              return null;
            },
          ),
          _TabsEdgeIntent: CallbackAction<_TabsEdgeIntent>(
            onInvoke: (i) {
              _edge(i.last);
              return null;
            },
          ),
        },
        child: list,
      ),
    );

    final content = currentItem?.content;
    final hasContent = widget.items.any((i) => i.content != null);
    if (!hasContent) return list;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: widget.expand
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        list,
        SizedBox(height: widget.contentGap),
        _RubberTabsPanel(
          valueKey: _TabId(current),
          child: content ?? const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Wraps tab values so they never collide with other indicator ids.
@immutable
class _TabId {
  const _TabId(this.value);
  final Object? value;

  @override
  bool operator ==(Object other) => other is _TabId && other.value == value;

  @override
  int get hashCode => Object.hash(_TabId, value);
}

class _RubberTab<T> extends StatefulWidget {
  const _RubberTab({
    required this.item,
    required this.selected,
    required this.focusNode,
    required this.line,
    required this.activeInk,
    required this.onSelect,
  });

  final RubberTabsItem<T> item;
  final bool selected;
  final FocusNode focusNode;
  final bool line;
  final Color activeInk;
  final VoidCallback onSelect;

  @override
  State<_RubberTab<T>> createState() => _RubberTabState<T>();
}

class _RubberTabState<T> extends State<_RubberTab<T>> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final item = widget.item;
    final enabled = item.enabled;
    final Color ink;
    if (widget.selected) {
      ink = widget.line ? theme.foreground : widget.activeInk;
    } else {
      ink = _hovered && enabled ? theme.foreground : theme.mutedForeground;
    }

    Widget label = AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 180),
      style: theme.textStyle.copyWith(
        fontSize: 14,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      child: item.label,
    );
    if (item.icon != null) {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTheme.merge(
            data: IconThemeData(size: 16, color: ink),
            child: item.icon!,
          ),
          const SizedBox(width: 7),
          Flexible(child: label),
        ],
      );
    }
    label = Center(widthFactor: 1, heightFactor: 1, child: label);

    final radius = math.max(4.0, theme.radius - 4);
    Widget tab = CustomPaint(
      foregroundPainter: _FocusRingPainter(
        visible: _focused,
        color: theme.focusRing,
        radius: radius,
      ),
      child: Padding(
        padding: widget.line
            ? const EdgeInsets.fromLTRB(14, 8, 14, 14)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: label,
      ),
    );
    if (widget.line) {
      tab = Stack(
        clipBehavior: Clip.none,
        children: [
          tab,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: 1,
              child: FractionallySizedBox(
                widthFactor: 0.6,
                child: RubberIndicatorTarget(
                  id: _TabId(item.value),
                  child: const SizedBox(height: 5),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return MergeSemantics(
      child: Semantics(
        container: true,
        role: SemanticsRole.tab,
        selected: widget.selected,
        enabled: enabled,
        label: item.semanticLabel,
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
                widget.onSelect();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? widget.onSelect : null,
            child: RubberFade(opacity: enabled ? 1 : 0.45, child: tab),
          ),
        ),
      ),
    );
  }
}

/// A soft rounded focus ring painted around a tab (cheaper than a body).
class _FocusRingPainter extends CustomPainter {
  _FocusRingPainter({
    required this.visible,
    required this.color,
    required this.radius,
  });

  final bool visible;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;
    final r = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      Radius.circular(radius),
    );
    canvas.drawRRect(
      r.inflate(1.5),
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter old) =>
      old.visible != visible || old.color != color || old.radius != radius;
}

/// The groove the line variant's tabs stand on.
class _BaselinePainter extends CustomPainter {
  _BaselinePainter(this.theme);

  final RubberThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 2.5;
    canvas.drawLine(
      Offset(0, y - 0.4),
      Offset(size.width, y - 0.4),
      Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = theme.glow
            ? const Color(0xB3000000)
            : theme.surface.deep.withValues(alpha: 0.3),
    );
    canvas.drawLine(
      Offset(0, y + 1.3),
      Offset(size.width, y + 1.3),
      Paint()
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round
        ..color = theme.glow
            ? theme.surface.rim.withValues(alpha: 0.14)
            : const Color(0xE6FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_BaselinePainter old) => old.theme != theme;
}

/// Shows the active tab's content; settles like rubber when it switches.
class _RubberTabsPanel extends StatefulWidget {
  const _RubberTabsPanel({required this.valueKey, required this.child});

  final Object valueKey;
  final Widget child;

  @override
  State<_RubberTabsPanel> createState() => _RubberTabsPanelState();
}

class _RubberTabsPanelState extends State<_RubberTabsPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: 1,
  );

  @override
  void didUpdateWidget(_RubberTabsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.valueKey != widget.valueKey &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      role: SemanticsRole.tabPanel,
      container: true,
      explicitChildNodes: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          // Lands slightly squashed and wide, then rings back to its shape.
          final ring = math.exp(-6 * t) * (1 - t) * math.cos(t * 13);
          final sx = 1 + 0.025 * ring;
          final sy = 1 - 0.055 * ring;
          final dy = 6 * (1 - Curves.easeOutCubic.transform(t));
          return RubberFade(
            opacity: math.min(1, t * 4),
            child: Transform(
              alignment: Alignment.topCenter,
              transform: Matrix4.diagonal3Values(sx, sy, 1)
                ..setTranslationRaw(0, dy, 0),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<Object>(widget.valueKey),
          child: widget.child,
        ),
      ),
    );
  }
}
