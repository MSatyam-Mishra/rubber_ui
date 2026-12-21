import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// Damped spring: overshoots a little and wobbles into place.
class _JellyCurve extends Curve {
  const _JellyCurve();

  @override
  double transformInternal(double t) =>
      1 - math.exp(-6.5 * t) * math.cos(12 * t) * (1 - t);
}

final Set<LogicalKeyboardKey> _modifiers = <LogicalKeyboardKey>{
  LogicalKeyboardKey.shiftLeft,
  LogicalKeyboardKey.shiftRight,
  LogicalKeyboardKey.controlLeft,
  LogicalKeyboardKey.controlRight,
  LogicalKeyboardKey.altLeft,
  LogicalKeyboardKey.altRight,
  LogicalKeyboardKey.metaLeft,
  LogicalKeyboardKey.metaRight,
};

bool _fromKeyboard() => HardwareKeyboard.instance.logicalKeysPressed.any(
  (k) => !_modifiers.contains(k),
);

/// Site navigation: a row of triggers whose rich content opens in ONE
/// rubber panel below them.
///
/// ```dart
/// RubberNavigationMenu(children: [
///   RubberNavigationMenuItem(label: const Text('Components'), content: myGrid),
///   RubberNavigationMenuLink(onPressed: () {}, child: const Text('Docs')),
/// ])
/// ```
///
/// Hover (or click) a [RubberNavigationMenuItem] to open its content. While
/// the pointer moves between triggers the panel stays open: the new content
/// slides in from the side it came from and the panel springs to its new
/// size like jelly. ONE rubber blob marks the hovered / open trigger and
/// slides between them; chevrons flip with a wobble. Keyboard: ArrowLeft/
/// Right move between triggers, Enter/Space toggle, ArrowDown jumps into the
/// content, Escape closes and returns focus to the trigger.
class RubberNavigationMenu extends StatefulWidget {
  const RubberNavigationMenu({
    super.key,
    required this.children,
    this.align = RubberAlign.start,
    this.gap = 8,
    this.openDelay = const Duration(milliseconds: 150),
    this.closeDelay = const Duration(milliseconds: 200),
    this.color,
    this.semanticLabel,
  });

  /// [RubberNavigationMenuItem]s and [RubberNavigationMenuLink]s.
  final List<Widget> children;

  /// How the panel lines up under the row of triggers.
  final RubberAlign align;

  /// Space between the triggers and the panel.
  final double gap;

  /// How long the pointer rests on a trigger before the panel opens.
  final Duration openDelay;

  /// How long the panel stays after the pointer leaves it and the triggers.
  final Duration closeDelay;

  /// Rubber of the panel (defaults to the theme's surface).
  final RubberColor? color;
  final String? semanticLabel;

  /// Closes the navigation menu around [context], e.g. from a custom card
  /// placed in an item's content.
  static void close(BuildContext context) {
    final nav =
        context.getInheritedWidgetOfExactType<_NavContentScope>()?.nav ??
        context.getInheritedWidgetOfExactType<_NavSlot>()?.nav;
    nav?._close(focusTrigger: true);
  }

  @override
  State<RubberNavigationMenu> createState() => _RubberNavigationMenuState();
}

class _RubberNavigationMenuState extends State<RubberNavigationMenu> {
  final MenuController _controller = MenuController();
  final List<FocusNode> _nodes = [];
  final FocusNode _contentNode = FocusNode(
    debugLabel: 'RubberNavigationMenu content',
    canRequestFocus: false,
    skipTraversal: true,
  );
  final RubberController _panel = RubberController();
  int? _active;
  bool _closing = false;
  int? _hover;
  int? _focused;
  int? _suppressHover;
  Object? _contentHover;
  int _direction = 0;
  bool _keyboard = false;
  Timer? _openTimer;
  Timer? _closeTimer;

  bool get _shownOpen => _active != null && !_closing;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(RubberNavigationMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
    if (_active != null && _active! >= widget.children.length) _close();
  }

  void _sync() {
    while (_nodes.length < widget.children.length) {
      _nodes.add(
        FocusNode(debugLabel: 'RubberNavigationMenu trigger ${_nodes.length}'),
      );
    }
    while (_nodes.length > widget.children.length) {
      _nodes.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    _openTimer?.cancel();
    _closeTimer?.cancel();
    for (final n in _nodes) {
      n.dispose();
    }
    _contentNode.dispose();
    super.dispose();
  }

  RubberNavigationMenuItem? _item(int i) {
    final child = i < widget.children.length ? widget.children[i] : null;
    return child is RubberNavigationMenuItem && child.enabled ? child : null;
  }

  void _cancelTimers() {
    _openTimer?.cancel();
    _openTimer = null;
    _closeTimer?.cancel();
    _closeTimer = null;
  }

  void _open(int i, {bool focusContent = false}) {
    _cancelTimers();
    if (_item(i) == null) return;
    final wasOpen = _shownOpen;
    final previous = _active;
    if (!_controller.isOpen || _closing) _controller.open();
    setState(() {
      _direction = wasOpen && previous != null && previous != i
          ? (i > previous ? 1 : -1)
          : 0;
      _active = i;
      _closing = false;
      _contentHover = null;
    });
    if (wasOpen && previous != i) _panel.jiggle(0.35);
    if (focusContent) {
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => _focusFirstInContent(),
      );
    }
  }

  void _close({bool focusTrigger = false}) {
    _cancelTimers();
    final active = _active;
    if (focusTrigger &&
        active != null &&
        active < _nodes.length &&
        _contentNode.hasFocus) {
      _nodes[active].requestFocus();
    }
    if (_controller.isOpen && !_closing) {
      setState(() => _closing = true);
      _controller.close();
    }
  }

  void _handleClosed() {
    if (!mounted) return;
    setState(() {
      _active = null;
      _closing = false;
      _contentHover = null;
    });
  }

  void _scheduleClose() {
    _closeTimer?.cancel();
    _closeTimer = null;
    if (!_shownOpen) return;
    _closeTimer = Timer(widget.closeDelay, () {
      _closeTimer = null;
      if (mounted) _close();
    });
  }

  void _cancelClose() {
    _closeTimer?.cancel();
    _closeTimer = null;
  }

  void _hoverTrigger(int i) {
    if (_hover != i) setState(() => _hover = i);
    if (_item(i) == null) {
      // A plain link: the close timer (if any) keeps running.
      _openTimer?.cancel();
      _openTimer = null;
      return;
    }
    _cancelClose();
    if (_suppressHover == i) return;
    if (_shownOpen) {
      if (_active != i) _open(i);
      return;
    }
    _openTimer?.cancel();
    _openTimer = Timer(widget.openDelay, () {
      _openTimer = null;
      if (mounted && _hover == i) _open(i);
    });
  }

  void _exitTrigger(int i) {
    if (_hover == i) setState(() => _hover = null);
    if (_suppressHover == i) _suppressHover = null;
    _openTimer?.cancel();
    _openTimer = null;
    _scheduleClose();
  }

  void _toggle(int i) {
    if (_shownOpen && _active == i) {
      _close();
      _suppressHover = i;
    } else {
      _open(i);
    }
  }

  void _setContentHover(Object? id) {
    if (_contentHover != id && mounted) setState(() => _contentHover = id);
  }

  void _focusChanged(int i, bool focused) {
    setState(() {
      if (focused) {
        _focused = i;
        if (_fromKeyboard()) _keyboard = true;
      } else if (_focused == i) {
        _focused = null;
      }
    });
  }

  void _focusFirstInContent() {
    if (!mounted) return;
    final nodes = [
      for (final n in _contentNode.traversalDescendants)
        if (n.canRequestFocus && n.context != null) n,
    ];
    if (nodes.isEmpty) return;
    Offset pos(FocusNode n) {
      final box = n.context!.findRenderObject();
      return box is RenderBox && box.attached && box.hasSize
          ? box.localToGlobal(Offset.zero)
          : Offset.infinite;
    }

    nodes.sort((a, b) {
      final pa = pos(a), pb = pos(b);
      final dy = pa.dy.compareTo(pb.dy);
      return dy != 0 ? dy : pa.dx.compareTo(pb.dx);
    });
    nodes.first.requestFocus();
  }

  int? _neighbour(int from, int delta) {
    for (
      var j = from + delta;
      j >= 0 && j < widget.children.length;
      j += delta
    ) {
      if (_nodes[j].canRequestFocus) return j;
    }
    return null;
  }

  KeyEventResult _triggerKey(int i, KeyEvent event, VoidCallback? activate) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (!_keyboard) setState(() => _keyboard = true);
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowLeft) {
      final j = _neighbour(i, key == LogicalKeyboardKey.arrowRight ? 1 : -1);
      if (j != null) {
        _nodes[j].requestFocus();
        if (_shownOpen && _item(j) != null) _open(j);
      }
    } else if (key == LogicalKeyboardKey.home ||
        key == LogicalKeyboardKey.end) {
      final first = key == LogicalKeyboardKey.home;
      final j = _neighbour(first ? -1 : widget.children.length, first ? 1 : -1);
      if (j != null) _nodes[j].requestFocus();
    } else if (key == LogicalKeyboardKey.arrowDown) {
      if (_item(i) != null) _open(i, focusContent: true);
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) activate?.call();
    } else if (key == LogicalKeyboardKey.escape && _shownOpen) {
      _close();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  KeyEventResult _contentKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _close(focusTrigger: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildBar(BuildContext context) {
    final theme = RubberTheme.of(context);
    final blob =
        _hover ??
        (_shownOpen ? _active : null) ??
        (_keyboard ? _focused : null);
    // A Wrap is a plain row while everything fits, and wraps the triggers
    // instead of overflowing on narrow screens.
    Widget row = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _NavSlot(
            nav: this,
            index: i,
            open: _shownOpen && _active == i,
            highlighted: blob == i,
            focusVisible: _keyboard && _focused == i,
            child: widget.children[i],
          ),
      ],
    );
    row = RubberIndicator(
      active: blob,
      color: theme.secondary,
      texture: RubberTexture.none,
      borderRadius: theme.radius * 0.6,
      elevation: 0.6,
      surfaceOpacity: _shownOpen ? 1 : 0.8,
      child: row,
    );
    row = TapRegion(
      groupId: _controller,
      onTapOutside: (_) {
        if (_shownOpen) _close();
      },
      child: row,
    );
    row = Listener(
      onPointerDown: (_) {
        if (_keyboard) setState(() => _keyboard = false);
      },
      child: row,
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: row,
    );
  }

  Widget _buildPanel(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.color ?? theme.surface;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final i = _active;
    final item = i == null ? null : _item(i);
    Widget body = _NavSwitcher(
      contentKey: i,
      direction: _direction,
      child: item == null
          ? const SizedBox.shrink()
          : KeyedSubtree(key: ValueKey<int>(i!), child: item.content),
    );
    body = AnimatedSize(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 700),
      curve: const _JellyCurve(),
      alignment: Alignment.topLeft,
      child: body,
    );
    // Keeps the hover blob measuring while the panel pops / jiggles.
    body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SettlePing(key: ValueKey<int?>(i)),
        body,
      ],
    );
    body = RubberIndicator(
      active: _contentHover,
      color: theme.secondary,
      texture: RubberTexture.none,
      borderRadius: theme.radius * 0.6,
      elevation: 0.4,
      child: body,
    );
    Widget panel = RubberBody(
      controller: _panel,
      color: color,
      padding: const EdgeInsets.all(8),
      elevation: 2,
      squishiness: 0.6,
      entrance: RubberEntrance.jiggle,
      child: DefaultTextStyle.merge(
        style: theme.textStyle.copyWith(color: color.on),
        child: body,
      ),
    );
    panel = Focus(
      focusNode: _contentNode,
      onKeyEvent: _contentKey,
      child: FocusTraversalGroup(child: panel),
    );
    panel = MouseRegion(
      onEnter: (_) => _cancelClose(),
      onExit: (_) => _scheduleClose(),
      child: panel,
    );
    return _NavContentScope(
      nav: this,
      child: Semantics(container: true, explicitChildNodes: true, child: panel),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RubberAnchor(
      controller: _controller,
      side: RubberSide.bottom,
      align: widget.align,
      gap: widget.gap,
      closeOnOutsideTap: false,
      onClose: _handleClosed,
      overlayBuilder: (context, controller) => _buildPanel(context),
      builder: (context, controller, _) => _buildBar(context),
    );
  }
}

/// Repaints every frame for a moment so the hover blob re-measures its
/// target while the panel's pop / jiggle transform settles.
class _SettlePing extends StatefulWidget {
  const _SettlePing({super.key});

  @override
  State<_SettlePing> createState() => _SettlePingState();
}

class _SettlePingState extends State<_SettlePing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _PingPainter(_c));
}

class _PingPainter extends CustomPainter {
  _PingPainter(Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool shouldRepaint(_PingPainter oldDelegate) => false;
}

class _NavSlot extends InheritedWidget {
  const _NavSlot({
    required this.nav,
    required this.index,
    required this.open,
    required this.highlighted,
    required this.focusVisible,
    required super.child,
  });

  final _RubberNavigationMenuState nav;
  final int index;
  final bool open;
  final bool highlighted;
  final bool focusVisible;

  @override
  bool updateShouldNotify(_NavSlot oldWidget) =>
      oldWidget.nav != nav ||
      oldWidget.index != index ||
      oldWidget.open != open ||
      oldWidget.highlighted != highlighted ||
      oldWidget.focusVisible != focusVisible;
}

class _NavContentScope extends InheritedWidget {
  const _NavContentScope({required this.nav, required super.child});

  final _RubberNavigationMenuState nav;

  @override
  bool updateShouldNotify(_NavContentScope oldWidget) => oldWidget.nav != nav;
}

/// Cross-slides between the contents of two items, from the side the
/// pointer came from.
class _NavSwitcher extends StatefulWidget {
  const _NavSwitcher({
    required this.contentKey,
    required this.direction,
    required this.child,
  });

  final Object? contentKey;
  final int direction;
  final Widget child;

  @override
  State<_NavSwitcher> createState() => _NavSwitcherState();
}

class _NavSwitcherState extends State<_NavSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    value: 1,
  );
  Widget? _previous;
  int _dir = 0;

  @override
  void didUpdateWidget(_NavSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contentKey == widget.contentKey ||
        oldWidget.contentKey == null ||
        widget.contentKey == null) {
      return;
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _previous = null;
      _c.value = 1;
      return;
    }
    _previous = oldWidget.child;
    _dir = widget.direction;
    _c.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted) setState(() => _previous = null);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_c.value);
        final previous = _c.isAnimating ? _previous : null;
        const shift = 40.0;
        return LayoutBuilder(
          builder: (context, constraints) => Stack(
            clipBehavior: Clip.none,
            children: [
              if (previous != null)
                Positioned(
                  key: const ValueKey<String>('previous'),
                  left: 0,
                  top: 0,
                  child: IgnorePointer(
                    child: ExcludeFocus(
                      child: RubberFade(
                        opacity: (1 - t * 1.5).clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(-_dir * shift * t, 0),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth,
                            ),
                            child: previous,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              KeyedSubtree(
                key: const ValueKey<String>('current'),
                child: RubberFade(
                  opacity: previous != null ? t : 1,
                  child: Transform.translate(
                    offset: Offset(
                      previous != null ? _dir * shift * (1 - t) : 0,
                      0,
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The focusable, hoverable trigger shared by items and top-level links.
class _NavTrigger extends StatelessWidget {
  const _NavTrigger({
    required this.slot,
    required this.enabled,
    required this.onActivate,
    required this.child,
    this.expanded,
    this.link = false,
  });

  final _NavSlot slot;
  final bool enabled;
  final VoidCallback? onActivate;
  final Widget child;
  final bool? expanded;
  final bool link;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final nav = slot.nav;
    final i = slot.index;
    final ink = slot.highlighted ? theme.secondary.on : null;
    Widget content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: ink,
        ),
        child: IconTheme.merge(
          data: IconThemeData(size: 15, color: ink),
          child: child,
        ),
      ),
    );
    content = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radius * 0.6),
        border: Border.all(
          color: slot.focusVisible ? theme.focusRing : const Color(0x00000000),
          width: 1.6,
        ),
      ),
      child: content,
    );
    return Semantics(
      button: !link,
      link: link,
      enabled: enabled,
      expanded: expanded,
      onTap: enabled ? onActivate : null,
      child: Focus(
        focusNode: nav._nodes[i],
        canRequestFocus: enabled,
        onKeyEvent: (node, event) =>
            nav._triggerKey(i, event, enabled ? onActivate : null),
        onFocusChange: (f) => nav._focusChanged(i, f),
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onEnter: (_) => nav._hoverTrigger(i),
          onExit: (_) => nav._exitTrigger(i),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: enabled ? onActivate : null,
            child: RubberIndicatorTarget(
              id: i,
              child: RubberFade(opacity: enabled ? 1 : 0.5, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavChevron extends StatelessWidget {
  const _NavChevron({required this.open});

  final bool open;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedRotation(
      turns: open ? 0.5 : 0,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 560),
      curve: const _JellyCurve(),
      child: const RubberIcon(RubberIcons.chevronDown, size: 14),
    );
  }
}

/// A trigger of a [RubberNavigationMenu] whose [content] opens in the
/// shared rubber panel below the menu.
class RubberNavigationMenuItem extends StatelessWidget {
  const RubberNavigationMenuItem({
    super.key,
    required this.label,
    required this.content,
    this.enabled = true,
  });

  final Widget label;

  /// Shown in the panel while this item is open: usually a grid of
  /// [RubberNavigationMenuLink]s.
  final Widget content;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final slot = context.dependOnInheritedWidgetOfExactType<_NavSlot>();
    assert(
      slot != null,
      'RubberNavigationMenuItem must be a child of a RubberNavigationMenu.',
    );
    if (slot == null) return label;
    return _NavTrigger(
      slot: slot,
      enabled: enabled,
      expanded: slot.open,
      onActivate: () => slot.nav._toggle(slot.index),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          label,
          const SizedBox(width: 5),
          _NavChevron(open: slot.open),
        ],
      ),
    );
  }
}

/// A link of a [RubberNavigationMenu].
///
/// As a direct child of the menu it is a plain trigger (no panel). Inside an
/// item's content it becomes a card with a title ([child]) and an optional
/// [description]; ONE blob slides between the hovered / focused cards.
/// Pressing it closes the menu.
class RubberNavigationMenuLink extends StatefulWidget {
  const RubberNavigationMenuLink({
    super.key,
    required this.child,
    this.description,
    this.leading,
    this.onPressed,
    this.active = false,
    this.closeOnPressed = true,
  });

  /// Title of the link.
  final Widget child;

  /// Muted text under the title (content cards), at most two lines.
  final Widget? description;
  final Widget? leading;

  /// Null disables the link.
  final VoidCallback? onPressed;

  /// Marks the current page.
  final bool active;

  /// Close the navigation menu when pressed.
  final bool closeOnPressed;

  @override
  State<RubberNavigationMenuLink> createState() =>
      _RubberNavigationMenuLinkState();
}

class _RubberNavigationMenuLinkState extends State<RubberNavigationMenuLink> {
  bool _hovered = false;
  bool _focused = false;

  void _press(_RubberNavigationMenuState? nav) {
    if (widget.onPressed == null) return;
    if (widget.closeOnPressed) nav?._close(focusTrigger: true);
    widget.onPressed!();
  }

  void _sync(_RubberNavigationMenuState nav) {
    if (_hovered || _focused) {
      nav._setContentHover(this);
    } else if (nav._contentHover == this) {
      nav._setContentHover(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final enabled = widget.onPressed != null;
    final activeInk = theme.glow
        ? theme.primary.colors.first
        : theme.primary.deep;
    Widget title = widget.child;
    if (widget.leading != null) {
      title = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          widget.leading!,
          const SizedBox(width: 8),
          Flexible(child: title),
        ],
      );
    }
    title = DefaultTextStyle.merge(
      style: TextStyle(color: widget.active ? activeInk : null),
      child: IconTheme.merge(
        data: IconThemeData(color: widget.active ? activeInk : null),
        child: title,
      ),
    );

    final content = context.getInheritedWidgetOfExactType<_NavContentScope>();
    if (content == null) {
      final slot = context.dependOnInheritedWidgetOfExactType<_NavSlot>();
      if (slot != null) {
        return _NavTrigger(
          slot: slot,
          enabled: enabled,
          link: true,
          onActivate: () {
            if (slot.nav._shownOpen) slot.nav._close();
            widget.onPressed?.call();
          },
          child: title,
        );
      }
    }
    final nav = content?.nav;

    Widget body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DefaultTextStyle.merge(
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
          child: IconTheme.merge(
            data: const IconThemeData(size: 16),
            child: title,
          ),
        ),
        if (widget.description != null) ...[
          const SizedBox(height: 4),
          DefaultTextStyle.merge(
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: theme.mutedForeground,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            child: widget.description!,
          ),
        ],
      ],
    );
    body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: body,
    );
    if (nav != null) body = RubberIndicatorTarget(id: this, child: body);
    return Semantics(
      link: true,
      enabled: enabled,
      onTap: enabled ? () => _press(nav) : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) {
          _focused = v;
          if (nav != null) _sync(nav);
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _press(nav);
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) {
            _hovered = enabled;
            if (nav != null) _sync(nav);
          },
          onExit: (_) {
            _hovered = false;
            if (nav != null) _sync(nav);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: enabled ? () => _press(nav) : null,
            child: RubberFade(opacity: enabled ? 1 : 0.5, child: body),
          ),
        ),
      ),
    );
  }
}
