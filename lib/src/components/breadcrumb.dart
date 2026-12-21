import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'popover.dart';

/// One step of a [RubberBreadcrumb].
@immutable
class RubberBreadcrumbItem {
  const RubberBreadcrumbItem({
    required this.label,
    this.icon,
    this.onPressed,
    this.semanticLabel,
  });

  /// Usually a [Text].
  final Widget label;

  /// Optional icon before the label (e.g. a home icon).
  final Widget? icon;

  /// Called when the link is activated. The last item is the current page
  /// and is never a link.
  final VoidCallback? onPressed;
  final String? semanticLabel;
}

/// Shows the path to the current page as a trail of links.
///
/// Links get a rubber-band underline that twangs when hovered or pressed,
/// and the chevrons between them wiggle as the pointer passes. The last
/// item is the current page. When there are more than [maxItems] items the
/// middle ones collapse into an ellipsis that opens a popover listing them.
class RubberBreadcrumb extends StatefulWidget {
  const RubberBreadcrumb({
    super.key,
    required this.items,
    this.separator,
    this.maxItems,
    this.itemsBeforeCollapse = 1,
    this.itemsAfterCollapse = 2,
    this.semanticLabel = 'Breadcrumb',
  }) : assert(itemsBeforeCollapse >= 0 && itemsAfterCollapse >= 1),
       assert(
         maxItems == null ||
             maxItems >= itemsBeforeCollapse + itemsAfterCollapse,
       );

  final List<RubberBreadcrumbItem> items;

  /// Replaces the chevron between items (e.g. `Text('/')`).
  final Widget? separator;

  /// Collapse the middle items when there are more than this many.
  final int? maxItems;

  /// Items kept at the start when collapsed.
  final int itemsBeforeCollapse;

  /// Items kept at the end when collapsed (includes the current page).
  final int itemsAfterCollapse;
  final String semanticLabel;

  @override
  State<RubberBreadcrumb> createState() => _RubberBreadcrumbState();
}

class _RubberBreadcrumbState extends State<RubberBreadcrumb> {
  /// Wiggle counters for the separators (index i sits after segment i).
  final List<int> _wiggles = [];
  final MenuController _menu = MenuController();

  void _poke(int separator) {
    if (separator < 0 || separator >= _wiggles.length) return;
    setState(() => _wiggles[separator]++);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final items = widget.items;
    final max = widget.maxItems;
    final collapse =
        max != null &&
        items.length > max &&
        items.length > widget.itemsBeforeCollapse + widget.itemsAfterCollapse;

    // Segments: an item index, or -1 for the ellipsis.
    final segments = <int>[];
    List<RubberBreadcrumbItem> hidden = const [];
    if (collapse) {
      final before = widget.itemsBeforeCollapse;
      final after = widget.itemsAfterCollapse;
      segments.addAll([for (var i = 0; i < before; i++) i]);
      segments.add(-1);
      segments.addAll([
        for (var i = items.length - after; i < items.length; i++) i,
      ]);
      hidden = items.sublist(before, items.length - after);
    } else {
      segments.addAll([for (var i = 0; i < items.length; i++) i]);
    }
    while (_wiggles.length < segments.length) {
      _wiggles.add(0);
    }

    final children = <Widget>[];
    for (var s = 0; s < segments.length; s++) {
      final index = segments[s];
      Widget segment;
      if (index < 0) {
        segment = _Ellipsis(
          controller: _menu,
          items: hidden,
          onHover: () {
            _poke(s - 1);
            _poke(s);
          },
        );
      } else if (index == items.length - 1) {
        segment = _CurrentPage(item: items[index]);
      } else {
        segment = _BreadcrumbLink(
          item: items[index],
          onHover: () {
            _poke(s - 1);
            _poke(s);
          },
        );
      }
      children.add(segment);
      if (s < segments.length - 1) {
        children.add(
          _Separator(
            wiggle: _wiggles[s],
            onHover: () => _poke(s),
            child: widget.separator,
          ),
        );
      }
    }

    return Semantics(
      container: true,
      label: widget.semanticLabel,
      explicitChildNodes: true,
      child: DefaultTextStyle.merge(
        style: theme.textStyle.copyWith(
          fontSize: 14,
          height: 1.3,
          color: theme.mutedForeground,
        ),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 6,
          children: children,
        ),
      ),
    );
  }
}

/// A link with a rubber-band underline that twangs on hover and press.
class _BreadcrumbLink extends StatefulWidget {
  const _BreadcrumbLink({required this.item, required this.onHover});

  final RubberBreadcrumbItem item;
  final VoidCallback onHover;

  @override
  State<_BreadcrumbLink> createState() => _BreadcrumbLinkState();
}

class _BreadcrumbLinkState extends State<_BreadcrumbLink>
    with SingleTickerProviderStateMixin {
  late final AnimationController _twang = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.item.onPressed != null;

  @override
  void dispose() {
    _twang.dispose();
    super.dispose();
  }

  void _activate() {
    if (!_enabled) return;
    _twang.forward(from: 0);
    widget.item.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final ink = _hovered && _enabled ? theme.foreground : theme.mutedForeground;
    final item = widget.item;
    Widget label = AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 160),
      style: theme.textStyle.copyWith(
        fontSize: 14,
        height: 1.3,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      child: item.label,
    );
    if (item.icon != null) {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTheme.merge(
            data: IconThemeData(size: 15, color: ink),
            child: item.icon!,
          ),
          const SizedBox(width: 6),
          label,
        ],
      );
    }
    label = CustomPaint(
      foregroundPainter: _TwangPainter(
        anim: _twang,
        color: ink,
        visible: _hovered && _enabled,
        focusColor: _focused ? theme.focusRing : null,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 3, 2, 6),
        child: label,
      ),
    );

    return Semantics(
      link: true,
      enabled: _enabled,
      label: item.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) {
          setState(() => _hovered = v);
          if (v && _enabled) {
            _twang.forward(from: 0);
            widget.onHover();
          }
        },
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
          onTap: _enabled ? _activate : null,
          child: label,
        ),
      ),
    );
  }
}

/// Paints the plucked rubber-band underline (and a focus ring).
class _TwangPainter extends CustomPainter {
  _TwangPainter({
    required this.anim,
    required this.color,
    required this.visible,
    this.focusColor,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final Color color;
  final bool visible;
  final Color? focusColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (focusColor != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).inflate(2),
          const Radius.circular(6),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = focusColor!,
      );
    }
    final t = anim.value;
    final ringing = anim.isAnimating;
    if (!visible && !ringing) return;
    final amp = 3.2 * math.exp(-5 * t) * math.cos(t * 38) * (1 - t);
    final y = size.height - 2.5;
    final x0 = 2.0, x1 = size.width - 2;
    final path = Path()..moveTo(x0, y);
    const steps = 24;
    for (var i = 1; i <= steps; i++) {
      final x = x0 + (x1 - x0) * i / steps;
      path.lineTo(x, y + amp * math.sin(math.pi * i / steps));
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: visible ? 1 : (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_TwangPainter old) =>
      old.color != color ||
      old.visible != visible ||
      old.focusColor != focusColor;
}

class _CurrentPage extends StatelessWidget {
  const _CurrentPage({required this.item});

  final RubberBreadcrumbItem item;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    Widget label = DefaultTextStyle.merge(
      style: TextStyle(fontWeight: FontWeight.w600, color: theme.foreground),
      child: item.label,
    );
    if (item.icon != null) {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTheme.merge(
            data: IconThemeData(size: 15, color: theme.foreground),
            child: item.icon!,
          ),
          const SizedBox(width: 6),
          label,
        ],
      );
    }
    return Semantics(
      label: item.semanticLabel,
      hint: 'Current page',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 3, 2, 6),
        child: label,
      ),
    );
  }
}

/// A chevron (or custom separator) that wiggles when [wiggle] changes or
/// the pointer crosses it.
class _Separator extends StatefulWidget {
  const _Separator({required this.wiggle, required this.onHover, this.child});

  final int wiggle;
  final VoidCallback onHover;
  final Widget? child;

  @override
  State<_Separator> createState() => _SeparatorState();
}

class _SeparatorState extends State<_Separator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didUpdateWidget(_Separator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wiggle != widget.wiggle) _wiggle();
  }

  void _wiggle() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    if (_c.isAnimating && _c.value < 0.2) return;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return ExcludeSemantics(
      child: MouseRegion(
        onEnter: (_) => widget.onHover(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = _c.value;
              final ring = _c.isAnimating ? math.exp(-5 * t) * (1 - t) : 0.0;
              final angle = 0.42 * ring * math.sin(t * 34);
              final dx = 2.2 * ring * math.sin(t * 34 + 0.8);
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.translationValues(dx, 0, 0)..rotateZ(angle),
                child: child,
              );
            },
            child: IconTheme.merge(
              data: IconThemeData(
                size: 15,
                color: theme.mutedForeground.withValues(alpha: 0.85),
              ),
              child:
                  widget.child ??
                  const RubberIcon(RubberIcons.chevronRight, size: 15),
            ),
          ),
        ),
      ),
    );
  }
}

/// The collapsed middle of a long breadcrumb: an ellipsis that opens a
/// popover listing the hidden items.
class _Ellipsis extends StatefulWidget {
  const _Ellipsis({
    required this.controller,
    required this.items,
    required this.onHover,
  });

  final MenuController controller;
  final List<RubberBreadcrumbItem> items;
  final VoidCallback onHover;

  @override
  State<_Ellipsis> createState() => _EllipsisState();
}

class _EllipsisState extends State<_Ellipsis> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberPopover(
      controller: widget.controller,
      width: null,
      align: RubberAlign.start,
      padding: const EdgeInsets.all(6),
      gap: 6,
      builder: (context, controller) {
        final ink = _hovered || controller.isOpen
            ? theme.foreground
            : theme.mutedForeground;
        return Semantics(
          button: true,
          label: 'Show ${widget.items.length} more',
          child: FocusableActionDetector(
            mouseCursor: SystemMouseCursors.click,
            onShowFocusHighlight: (v) => setState(() => _focused = v),
            onShowHoverHighlight: (v) {
              setState(() => _hovered = v);
              if (v) widget.onHover();
            },
            actions: <Type, Action<Intent>>{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  controller.toggle();
                  return null;
                },
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: controller.toggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: _hovered || controller.isOpen
                      ? theme.secondary.base.withValues(
                          alpha: theme.glow ? 0.55 : 0.6,
                        )
                      : null,
                  border: _focused
                      ? Border.all(color: theme.focusRing, width: 1.6)
                      : null,
                ),
                child: RubberIcon(
                  RubberIcons.moreHorizontal,
                  size: 16,
                  color: ink,
                ),
              ),
            ),
          ),
        );
      },
      content: _CollapsedList(
        items: widget.items,
        onSelect: (item) {
          widget.controller.close();
          item.onPressed?.call();
        },
      ),
    );
  }
}

class _CollapsedList extends StatefulWidget {
  const _CollapsedList({required this.items, required this.onSelect});

  final List<RubberBreadcrumbItem> items;
  final ValueChanged<RubberBreadcrumbItem> onSelect;

  @override
  State<_CollapsedList> createState() => _CollapsedListState();
}

class _CollapsedListState extends State<_CollapsedList> {
  int? _highlight;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowDown): NextFocusIntent(),
        SingleActivator(LogicalKeyboardKey.arrowUp): PreviousFocusIntent(),
      },
      child: MouseRegion(
        onExit: (_) => setState(() => _highlight = null),
        child: RubberIndicator(
          active: _highlight,
          color: theme.secondary,
          texture: RubberTexture.none,
          borderRadius: math.max(6, theme.radius * 0.6),
          elevation: 0.5,
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < widget.items.length; i++)
                  RubberIndicatorTarget(
                    id: i,
                    child: _CollapsedRow(
                      item: widget.items[i],
                      highlighted: _highlight == i,
                      onHighlight: (on) {
                        if (on) {
                          setState(() => _highlight = i);
                        } else if (_highlight == i) {
                          setState(() => _highlight = null);
                        }
                      },
                      onSelect: () => widget.onSelect(widget.items[i]),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CollapsedRow extends StatelessWidget {
  const _CollapsedRow({
    required this.item,
    required this.highlighted,
    required this.onHighlight,
    required this.onSelect,
  });

  final RubberBreadcrumbItem item;
  final bool highlighted;
  final ValueChanged<bool> onHighlight;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final ink = highlighted ? theme.secondary.on : theme.foreground;
    return Semantics(
      link: true,
      label: item.semanticLabel,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: onHighlight,
        onShowHoverHighlight: onHighlight,
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onSelect();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.icon != null) ...[
                  IconTheme.merge(
                    data: IconThemeData(size: 15, color: ink),
                    child: item.icon!,
                  ),
                  const SizedBox(width: 8),
                ],
                DefaultTextStyle.merge(
                  style: theme.textStyle.copyWith(
                    fontSize: 14,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: ink,
                  ),
                  child: item.label,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
