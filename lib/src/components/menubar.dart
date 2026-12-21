import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'menu.dart';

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

/// Whether a non-modifier key is held down (the action came from a keyboard).
bool _fromKeyboard() => HardwareKeyboard.instance.logicalKeysPressed.any(
  (k) => !_modifiers.contains(k),
);

/// A horizontal rubber bar of menus, like a desktop application's menubar.
///
/// ```dart
/// RubberMenubar(children: [
///   RubberMenubarMenu(label: const Text('File'), children: [
///     RubberMenuItem(shortcut: '⌘T', onSelected: () {}, child: const Text('New Tab')),
///   ]),
///   RubberMenubarMenu(label: const Text('Edit'), children: [...]),
/// ])
/// ```
///
/// Click a trigger to open its menu; while one is open, hovering another
/// trigger switches to it. ONE rubber blob marks the open (or hovered)
/// trigger and slides between triggers like goo. Keyboard: the bar is a
/// single tab stop, ArrowLeft/Right move between triggers, Enter/Space/
/// ArrowDown open a menu, and inside an open menu ArrowLeft/Right jump to the
/// neighbouring menu.
class RubberMenubar extends StatefulWidget {
  const RubberMenubar({
    super.key,
    required this.children,
    this.color,
    this.semanticLabel,
  });

  /// Usually [RubberMenubarMenu]s.
  final List<Widget> children;

  /// Rubber of the bar (defaults to the theme's surface).
  final RubberColor? color;
  final String? semanticLabel;

  @override
  State<RubberMenubar> createState() => _RubberMenubarState();
}

class _RubberMenubarState extends State<RubberMenubar> {
  final MenuController _group = MenuController();
  final List<MenuController> _controllers = [];
  final List<FocusNode> _nodes = [];
  int? _open;
  int? _hover;
  int? _focused;
  int _roving = 0;
  bool _keyboard = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(RubberMenubar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    while (_controllers.length < widget.children.length) {
      _controllers.add(MenuController());
      _nodes.add(
        FocusNode(debugLabel: 'RubberMenubar trigger ${_nodes.length}'),
      );
    }
    while (_controllers.length > widget.children.length) {
      _controllers.removeLast();
      _nodes.removeLast().dispose();
    }
    if (_roving >= _nodes.length) _roving = 0;
  }

  @override
  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  bool _enabled(int i) {
    final child = widget.children[i];
    return child is! RubberMenubarMenu || child.enabled;
  }

  void _opened(int i) {
    if (!mounted) return;
    setState(() {
      _open = i;
      _roving = i;
      _keyboard = _fromKeyboard();
    });
  }

  void _closed(int i) {
    if (mounted && _open == i) setState(() => _open = null);
  }

  void _openMenu(int i) {
    if (_enabled(i)) _controllers[i].open();
  }

  void _toggle(int i) {
    if (_controllers[i].isOpen) {
      _controllers[i].close();
      setState(() => _open = null);
    } else {
      _openMenu(i);
    }
  }

  void _hoverTrigger(int i) {
    if (_hover != i) setState(() => _hover = i);
    if (_open != null && _open != i && _group.isOpen && _enabled(i)) {
      _openMenu(i);
    }
  }

  void _exitTrigger(int i) {
    if (_hover == i) setState(() => _hover = null);
  }

  void _focusChanged(int i, bool focused) {
    setState(() {
      if (focused) {
        _focused = i;
        _roving = i;
        if (_fromKeyboard()) _keyboard = true;
      } else if (_focused == i) {
        _focused = null;
      }
    });
  }

  /// Moves to the next enabled trigger in [delta]'s direction (wrapping),
  /// opening its menu when [open].
  void _move(int from, int delta, {required bool open}) {
    final n = widget.children.length;
    for (var k = 1; k <= n; k++) {
      final j = ((from + delta * k) % n + n) % n;
      if (!_enabled(j)) continue;
      if (open) {
        _openMenu(j);
      } else {
        _nodes[j].requestFocus();
      }
      return;
    }
  }

  void _focusEdge(bool first) {
    final n = widget.children.length;
    for (var k = 0; k < n; k++) {
      final j = first ? k : n - 1 - k;
      if (_enabled(j)) {
        _nodes[j].requestFocus();
        return;
      }
    }
  }

  KeyEventResult _triggerKey(int i, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (!_keyboard) setState(() => _keyboard = true);
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight) {
      _move(i, 1, open: false);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _move(i, -1, open: false);
    } else if (key == LogicalKeyboardKey.home) {
      _focusEdge(true);
    } else if (key == LogicalKeyboardKey.end) {
      _focusEdge(false);
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent && !_controllers[i].isOpen) _openMenu(i);
    } else if (key == LogicalKeyboardKey.escape && _controllers[i].isOpen) {
      _controllers[i].close();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final active = _open ?? _hover ?? (_keyboard ? _focused : null);
    // A Wrap is a plain row while everything fits, and wraps the triggers
    // instead of overflowing on narrow screens.
    Widget row = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _MenubarSlot(
            bar: this,
            index: i,
            open: _open == i,
            highlighted: active == i,
            focusVisible: _keyboard && _focused == i && _open == null,
            tabStop: _roving == i,
            child: widget.children[i],
          ),
      ],
    );
    row = RubberIndicator(
      active: active,
      color: theme.secondary,
      texture: RubberTexture.none,
      borderRadius: theme.radius * 0.6,
      elevation: 0.6,
      surfaceOpacity: _open != null ? 1 : 0.7,
      child: row,
    );
    Widget bar = RubberBody(
      color: widget.color ?? theme.surface,
      padding: const EdgeInsets.all(4),
      borderRadius: theme.radius * 0.8,
      squishiness: 0.5,
      child: row,
    );
    bar = Listener(
      onPointerDown: (_) {
        if (_keyboard) setState(() => _keyboard = false);
      },
      child: bar,
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: RawMenuAnchorGroup(controller: _group, child: bar),
    );
  }
}

class _MenubarSlot extends InheritedWidget {
  const _MenubarSlot({
    required this.bar,
    required this.index,
    required this.open,
    required this.highlighted,
    required this.focusVisible,
    required this.tabStop,
    required super.child,
  });

  final _RubberMenubarState bar;
  final int index;
  final bool open;
  final bool highlighted;
  final bool focusVisible;
  final bool tabStop;

  @override
  bool updateShouldNotify(_MenubarSlot oldWidget) =>
      oldWidget.bar != bar ||
      oldWidget.index != index ||
      oldWidget.open != open ||
      oldWidget.highlighted != highlighted ||
      oldWidget.focusVisible != focusVisible ||
      oldWidget.tabStop != tabStop;
}

/// One menu of a [RubberMenubar]: a trigger in the bar ([label]) and the
/// rubber menu of [children] that drops from it.
class RubberMenubarMenu extends StatelessWidget {
  const RubberMenubarMenu({
    super.key,
    required this.label,
    required this.children,
    this.enabled = true,
    this.width,
    this.minWidth = 220,
    this.shortcutStyle = RubberMenuShortcutStyle.text,
    this.onOpen,
    this.onClose,
  });

  final Widget label;

  /// Menu entries ([RubberMenuItem], [RubberMenuCheckboxItem],
  /// [RubberMenuRadioGroup], [RubberSubmenu], [RubberMenuLabel],
  /// [RubberMenuSeparator], [RubberMenuGroup]).
  final List<Widget> children;
  final bool enabled;

  /// Fixed panel width; otherwise it sizes to its widest entry.
  final double? width;
  final double minWidth;
  final RubberMenuShortcutStyle shortcutStyle;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final slot = context.dependOnInheritedWidgetOfExactType<_MenubarSlot>();
    assert(
      slot != null,
      'RubberMenubarMenu must be a child of a RubberMenubar.',
    );
    if (slot == null) return label;
    final bar = slot.bar;
    final i = slot.index;
    return RubberMenuAnchor(
      controller: bar._controllers[i],
      returnFocus: bar._nodes[i],
      side: RubberSide.bottom,
      align: RubberAlign.start,
      gap: 10,
      width: width,
      minWidth: minWidth,
      shortcutStyle: shortcutStyle,
      onOpen: () {
        bar._opened(i);
        onOpen?.call();
      },
      onClose: () {
        bar._closed(i);
        onClose?.call();
      },
      onKeyboardExit: (direction) => bar._move(
        i,
        direction == TraversalDirection.right ? 1 : -1,
        open: true,
      ),
      builder: (context, controller, _) =>
          _MenubarTrigger(slot: slot, enabled: enabled, label: label),
      children: children,
    );
  }
}

class _MenubarTrigger extends StatelessWidget {
  const _MenubarTrigger({
    required this.slot,
    required this.enabled,
    required this.label,
  });

  final _MenubarSlot slot;
  final bool enabled;
  final Widget label;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final bar = slot.bar;
    final i = slot.index;
    final radius = theme.radius * 0.6;
    Widget content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: slot.highlighted ? theme.secondary.on : null,
        ),
        child: label,
      ),
    );
    content = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: slot.focusVisible ? theme.focusRing : const Color(0x00000000),
          width: 1.6,
        ),
      ),
      child: content,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      expanded: slot.open,
      onTap: enabled ? () => bar._toggle(i) : null,
      child: Focus(
        focusNode: bar._nodes[i],
        canRequestFocus: enabled,
        skipTraversal: !slot.tabStop,
        onKeyEvent: (node, event) => bar._triggerKey(i, event),
        onFocusChange: (f) => bar._focusChanged(i, f),
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onEnter: (_) => bar._hoverTrigger(i),
          onExit: (_) => bar._exitTrigger(i),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: enabled ? () => bar._toggle(i) : null,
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
