import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'toggle.dart';

/// Whether one or several items of a [RubberToggleGroup] can be on.
enum RubberToggleGroupType {
  /// At most one item is on (like radio buttons).
  single,

  /// Any number of items can be on.
  multiple,
}

/// One segment of a [RubberToggleGroup].
@immutable
class RubberToggleGroupItem<T> {
  const RubberToggleGroupItem({
    required this.value,
    this.icon,
    this.label,
    this.enabled = true,
    this.semanticLabel,
  }) : assert(
         icon != null || label != null,
         'An item needs an icon or a label.',
       );

  final T value;
  final Widget? icon;
  final Widget? label;
  final bool enabled;

  /// Describes icon-only items to screen readers.
  final String? semanticLabel;
}

/// A row of toggles moulded into one rubber bar.
///
/// In [RubberToggleGroupType.single] mode the highlight is one rubber blob
/// that slides from item to item like goo. In
/// [RubberToggleGroupType.multiple] mode each item pops its own rubber on
/// and off with a splat.
///
/// [value] holds the items that are on (at most one in single mode). The
/// group is one Tab stop; the arrow keys move between items and Enter /
/// Space toggles the focused one.
class RubberToggleGroup<T> extends StatefulWidget {
  const RubberToggleGroup({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.type = RubberToggleGroupType.single,
    this.variant = RubberToggleVariant.standard,
    this.size = RubberToggleSize.md,
    this.allowEmpty = true,
    this.color,
    this.semanticLabel,
  });

  final List<RubberToggleGroupItem<T>> items;

  /// Values of the items that are on.
  final Set<T> value;

  /// Null disables the group.
  final ValueChanged<Set<T>>? onChanged;
  final RubberToggleGroupType type;
  final RubberToggleVariant variant;
  final RubberToggleSize size;

  /// Single mode: whether tapping the selected item turns it off.
  final bool allowEmpty;

  /// Rubber of the "on" highlight. Defaults to the theme's primary.
  final RubberColor? color;
  final String? semanticLabel;

  @override
  State<RubberToggleGroup<T>> createState() => _RubberToggleGroupState<T>();
}

({double height, double padding, double icon, double font, double gap})
_groupMetrics(RubberToggleSize size) {
  return switch (size) {
    RubberToggleSize.sm => (
      height: 28.0,
      padding: 9.0,
      icon: 15.0,
      font: 13.0,
      gap: 6.0,
    ),
    RubberToggleSize.md => (
      height: 32.0,
      padding: 11.0,
      icon: 16.0,
      font: 13.5,
      gap: 7.0,
    ),
    RubberToggleSize.lg => (
      height: 38.0,
      padding: 14.0,
      icon: 18.0,
      font: 14.5,
      gap: 8.0,
    ),
  };
}

enum _Move { next, previous, first, last }

class _ToggleGroupMoveIntent extends Intent {
  const _ToggleGroupMoveIntent(this.move);

  final _Move move;
}

class _RubberToggleGroupState<T> extends State<RubberToggleGroup<T>> {
  static const Map<ShortcutActivator, Intent> _shortcuts =
      <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowRight): _ToggleGroupMoveIntent(
          _Move.next,
        ),
        SingleActivator(LogicalKeyboardKey.arrowDown): _ToggleGroupMoveIntent(
          _Move.next,
        ),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _ToggleGroupMoveIntent(
          _Move.previous,
        ),
        SingleActivator(LogicalKeyboardKey.arrowUp): _ToggleGroupMoveIntent(
          _Move.previous,
        ),
        SingleActivator(LogicalKeyboardKey.home): _ToggleGroupMoveIntent(
          _Move.first,
        ),
        SingleActivator(LogicalKeyboardKey.end): _ToggleGroupMoveIntent(
          _Move.last,
        ),
      };

  final RubberController _blob = RubberController();
  final RubberController _bar = RubberController();
  final List<FocusNode> _nodes = [];
  int? _hovered;
  int? _focusVisible;
  int? _roving;

  bool get _single => widget.type == RubberToggleGroupType.single;
  bool get _enabled => widget.onChanged != null;

  int? get _selectedIndex {
    if (!_single) return null;
    final i = widget.items.indexWhere((it) => widget.value.contains(it.value));
    return i < 0 ? null : i;
  }

  @override
  void initState() {
    super.initState();
    _syncNodes();
  }

  @override
  void didUpdateWidget(covariant RubberToggleGroup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncNodes();
    if (_single) {
      final before = oldWidget.items.indexWhere(
        (it) => oldWidget.value.contains(it.value),
      );
      final now = _selectedIndex ?? -1;
      if (before != now && now >= 0) _blob.jiggle(0.55);
    }
  }

  @override
  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _syncNodes() {
    while (_nodes.length < widget.items.length) {
      _nodes.add(
        FocusNode(debugLabel: 'RubberToggleGroup item ${_nodes.length}'),
      );
    }
    while (_nodes.length > widget.items.length) {
      _nodes.removeLast().dispose();
    }
    _applyRoving();
  }

  /// Only one item is a Tab stop: the focused one, else the selected one,
  /// else the first enabled one. The arrow keys reach the others.
  void _applyRoving() {
    var stop = _roving;
    if (stop == null ||
        stop >= widget.items.length ||
        !widget.items[stop].enabled) {
      stop = widget.items.indexWhere(
        (it) => it.enabled && widget.value.contains(it.value),
      );
      if (stop < 0) stop = widget.items.indexWhere((it) => it.enabled);
    }
    for (var i = 0; i < _nodes.length; i++) {
      _nodes[i].skipTraversal = i != stop;
    }
  }

  void _activate(int i) {
    final item = widget.items[i];
    if (!_enabled || !item.enabled) return;
    final next = <T>{...widget.value};
    if (_single) {
      if (next.contains(item.value)) {
        if (!widget.allowEmpty) {
          _blob.jiggle(0.4);
          return;
        }
        next.clear();
      } else {
        next
          ..clear()
          ..add(item.value);
      }
    } else if (!next.remove(item.value)) {
      next.add(item.value);
    }
    _bar.jiggle(0.25);
    widget.onChanged!(next);
  }

  void _move(int from, _Move move) {
    final n = widget.items.length;
    final enabled = [
      for (var i = 0; i < n; i++)
        if (widget.items[i].enabled) i,
    ];
    if (enabled.isEmpty) return;
    int target;
    switch (move) {
      case _Move.first:
        target = enabled.first;
      case _Move.last:
        target = enabled.last;
      case _Move.next:
        target = enabled.firstWhere(
          (i) => i > from,
          orElse: () => enabled.first,
        );
      case _Move.previous:
        target = enabled.lastWhere((i) => i < from, orElse: () => enabled.last);
    }
    _nodes[target].requestFocus();
  }

  Widget _buildItem(
    RubberThemeData theme,
    int i,
    RubberColor barColor,
    RubberColor fillColor,
  ) {
    final m = _groupMetrics(widget.size);
    final item = widget.items[i];
    final on = widget.value.contains(item.value);
    final enabled = _enabled && item.enabled;
    final iconOnly = item.label == null;
    final radius = theme.radius * 0.55;

    Widget content;
    final icon = item.icon == null
        ? null
        : IconTheme.merge(
            data: IconThemeData(size: m.icon),
            child: item.icon!,
          );
    if (icon != null && item.label != null) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          SizedBox(width: m.gap),
          Flexible(child: item.label!),
        ],
      );
    } else {
      content = icon ?? item.label!;
    }
    final hPad = iconOnly ? (m.height - m.icon) / 2 : m.padding;
    content = Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: math.max(0, m.height - 2 * hPad),
          minHeight: m.height,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: content),
      ),
    );
    content = TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: on ? fillColor.on : barColor.on),
      duration: const Duration(milliseconds: 180),
      builder: (context, color, child) => DefaultTextStyle.merge(
        style: TextStyle(
          color: color,
          fontSize: m.font,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
        child: IconTheme.merge(
          data: IconThemeData(color: color),
          child: child!,
        ),
      ),
      child: content,
    );

    // Hover tint: cheap, no extra rubber.
    final hover = _hovered == i && enabled && !on;
    content = TweenAnimationBuilder<double>(
      tween: Tween(end: hover ? 1 : 0),
      duration: const Duration(milliseconds: 140),
      builder: (context, h, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: (theme.glow ? barColor.rim : barColor.deep).withValues(
            alpha: (theme.glow ? 0.12 : 0.08) * h,
          ),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: child,
      ),
      child: content,
    );

    if (!_single) {
      content = _PopFill(
        on: on,
        color: fillColor,
        radius: radius,
        child: content,
      );
    }

    if (_focusVisible == i) {
      content = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: theme.focusRing, width: 2),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: content,
      );
    }

    content = RubberIndicatorTarget(id: i, child: content);

    return Semantics(
      container: true,
      button: true,
      toggled: on,
      enabled: enabled,
      label: item.semanticLabel,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: _nodes[i],
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onShowFocusHighlight: (v) => setState(() {
          if (v) {
            _focusVisible = i;
          } else if (_focusVisible == i) {
            _focusVisible = null;
          }
        }),
        onShowHoverHighlight: (v) => setState(() {
          if (v) {
            _hovered = i;
          } else if (_hovered == i) {
            _hovered = null;
          }
        }),
        onFocusChange: (focused) {
          if (focused) {
            _roving = i;
            _applyRoving();
          }
        },
        shortcuts: _shortcuts,
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate(i);
              return null;
            },
          ),
          _ToggleGroupMoveIntent: CallbackAction<_ToggleGroupMoveIntent>(
            onInvoke: (intent) {
              _move(i, intent.move);
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => _activate(i) : null,
          child: RubberFade(opacity: item.enabled ? 1 : 0.45, child: content),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final outline = widget.variant == RubberToggleVariant.outline;
    final barColor = outline ? theme.surface : theme.secondary;
    final fillColor = widget.color ?? theme.primary;
    final radius = theme.radius * 0.55;

    Widget row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.items.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          _buildItem(theme, i, barColor, fillColor),
        ],
      ],
    );
    if (_single) {
      row = RubberIndicator(
        active: _selectedIndex,
        color: fillColor,
        borderRadius: radius,
        elevation: 0.8,
        stiffness: 340,
        lag: 0.38,
        controller: _blob,
        child: row,
      );
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: RubberAnimatedFade(
        opacity: _enabled ? 1 : 0.5,
        duration: const Duration(milliseconds: 150),
        child: RubberBody(
          controller: _bar,
          color: barColor,
          texture: RubberTexture.none,
          padding: const EdgeInsets.all(3),
          borderRadius: radius + 3,
          elevation: outline ? 0.45 : 0.7,
          surfaceOpacity: outline ? 0.6 : 1,
          ringColor: outline
              ? theme.mutedForeground.withValues(alpha: theme.glow ? 0.3 : 0.18)
              : null,
          ringWidth: outline ? 1 : 0,
          interactive: _enabled,
          squishiness: 0.45,
          child: row,
        ),
      ),
    );
  }
}

/// Rubber that pops in behind an item that turns on (multiple mode).
class _PopFill extends StatefulWidget {
  const _PopFill({
    required this.on,
    required this.color,
    required this.radius,
    required this.child,
  });

  final bool on;
  final RubberColor color;
  final double radius;
  final Widget child;

  @override
  State<_PopFill> createState() => _PopFillState();
}

class _PopFillState extends State<_PopFill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 540),
    reverseDuration: const Duration(milliseconds: 170),
    value: widget.on ? 1 : 0,
  );

  /// Whether the rubber was switched on by the user (so it splats in);
  /// items that start out on just sit there.
  bool _popped = false;

  @override
  void didUpdateWidget(_PopFill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.on != widget.on) {
      if (widget.on) {
        _popped = true;
        _c.forward(from: 0);
      } else {
        _c.reverse();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final v = _c.value;
                if (v <= 0.001) return const SizedBox.shrink();
                final reversing = _c.status == AnimationStatus.reverse;
                final scale = reversing
                    ? 0.55 + 0.45 * v
                    : 1 - math.exp(-6 * v) * math.cos(11 * v) * (1 - v) * 0.8;
                return RubberFade(
                  opacity: reversing ? v : (v * 4).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: scale,
                    child: RubberBody(
                      color: widget.color,
                      borderRadius: widget.radius,
                      interactive: false,
                      elevation: 0.8,
                      entrance: _popped
                          ? RubberEntrance.splat
                          : RubberEntrance.none,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}
