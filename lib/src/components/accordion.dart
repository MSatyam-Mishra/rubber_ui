import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_theme.dart';

/// Whether one or several accordion items may be open at once.
enum RubberAccordionType { single, multiple }

/// One section of a [RubberAccordion].
@immutable
class RubberAccordionItem {
  const RubberAccordionItem({
    required this.value,
    required this.title,
    required this.content,
    this.leading,
    this.enabled = true,
    this.color,
  });

  /// Identifies the item in the accordion's open set.
  final Object value;
  final Widget title;
  final Widget content;
  final Widget? leading;
  final bool enabled;
  final RubberColor? color;
}

/// A vertically stacked set of rubber panels that expand to reveal content.
///
/// Opening a panel springs it open with a slight overshoot; its bottom edge
/// trails the growth and wobbles into place, and the chevron spins with the
/// same spring.
class RubberAccordion extends StatefulWidget {
  const RubberAccordion({
    super.key,
    required this.items,
    this.type = RubberAccordionType.single,
    this.collapsible = true,
    this.initialValue = const <Object>{},
    this.value,
    this.onChanged,
    this.spacing = 12,
    this.color,
  });

  final List<RubberAccordionItem> items;
  final RubberAccordionType type;

  /// In single mode: whether the open item can be closed again.
  final bool collapsible;

  /// Items open at start (uncontrolled mode).
  final Set<Object> initialValue;

  /// Open items (controlled mode). When non-null, [onChanged] must update it.
  final Set<Object>? value;
  final ValueChanged<Set<Object>>? onChanged;
  final double spacing;

  /// Rubber material for every item (defaults to the theme surface).
  final RubberColor? color;

  @override
  State<RubberAccordion> createState() => _RubberAccordionState();
}

class _RubberAccordionState extends State<RubberAccordion> {
  late Set<Object> _open = {...widget.initialValue};

  Set<Object> get _current => widget.value ?? _open;

  void _toggle(Object value) {
    final next = {..._current};
    if (next.contains(value)) {
      if (widget.type == RubberAccordionType.single && !widget.collapsible) {
        return;
      }
      next.remove(value);
    } else {
      if (widget.type == RubberAccordionType.single) next.clear();
      next.add(value);
    }
    if (widget.value == null) setState(() => _open = next);
    widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final open = _current;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.items.length; i++) ...[
          if (i > 0) SizedBox(height: widget.spacing),
          _RubberAccordionTile(
            key: ValueKey<Object>(widget.items[i].value),
            item: widget.items[i],
            color: widget.items[i].color ?? widget.color,
            expanded: open.contains(widget.items[i].value),
            onToggle: () => _toggle(widget.items[i].value),
          ),
        ],
      ],
    );
  }
}

class _RubberAccordionTile extends StatefulWidget {
  const _RubberAccordionTile({
    super.key,
    required this.item,
    required this.expanded,
    required this.onToggle,
    this.color,
  });

  final RubberAccordionItem item;
  final bool expanded;
  final VoidCallback onToggle;
  final RubberColor? color;

  @override
  State<_RubberAccordionTile> createState() => _RubberAccordionTileState();
}

class _RubberAccordionTileState extends State<_RubberAccordionTile>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 230,
    damping: 14,
  );

  late final AnimationController _expand = AnimationController.unbounded(
    vsync: this,
    value: widget.expanded ? 1 : 0,
  );
  final RubberController _rubber = RubberController();
  bool _focused = false;

  @override
  void didUpdateWidget(_RubberAccordionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded != widget.expanded) {
      _expand.animateWith(
        SpringSimulation(
          _spring,
          _expand.value,
          widget.expanded ? 1 : 0,
          _expand.velocity,
          snapToEnd: true,
        ),
      );
      _rubber.jiggle(0.55);
    }
  }

  @override
  void dispose() {
    _expand.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.color ?? theme.surface;
    final item = widget.item;

    final header = FocusableActionDetector(
      enabled: item.enabled,
      mouseCursor: item.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onToggle();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        expanded: widget.expanded,
        enabled: item.enabled,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: item.enabled ? widget.onToggle : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
            child: Row(
              children: [
                if (item.leading != null) ...[
                  item.leading!,
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                    child: item.title,
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedBuilder(
                  animation: _expand,
                  builder: (context, child) => Transform.rotate(
                    angle: _expand.value * math.pi,
                    child: child,
                  ),
                  child: const RubberIcon(RubberIcons.chevronDown, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final content = AnimatedBuilder(
      animation: _expand,
      builder: (context, child) {
        final v = _expand.value;
        if (v <= 0.002) return const SizedBox.shrink();
        return ClipRect(
          clipBehavior: v >= 0.999 && v <= 1.001 ? Clip.none : Clip.hardEdge,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: v,
            child: SizedBox(
              width: double.infinity,
              child: RubberFade(opacity: v.clamp(0.0, 1.0), child: child),
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            color: color.on.withValues(alpha: 0.78),
            height: 1.55,
          ),
          child: item.content,
        ),
      ),
    );

    return RubberFade(
      opacity: item.enabled ? 1 : 0.55,
      child: RubberBody(
        controller: _rubber,
        color: color,
        focused: _focused,
        interactive: item.enabled,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [header, content],
        ),
      ),
    );
  }
}
