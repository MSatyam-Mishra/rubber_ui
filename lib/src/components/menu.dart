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
import 'kbd.dart';

// Shared building blocks of the menus (dropdown menu, context menu,
// menubar): a rubber list panel with ONE goo highlight blob, and the
// entries that go into it.

/// How the `shortcut` of a menu item is drawn.
enum RubberMenuShortcutStyle {
  /// Muted, widely spaced text (`⇧⌘P`), like a native menu.
  text,

  /// A little rubber keycap ([RubberKbd]) per key.
  keycaps,
}

/// Called when the arrow keys try to leave a menu sideways: ArrowLeft in the
/// top-level list, or ArrowRight on an entry without a submenu. Menubars use
/// it to move to the neighbouring menu.
typedef RubberMenuExitCallback = void Function(TraversalDirection direction);

final Set<LogicalKeyboardKey> _modifierKeys = <LogicalKeyboardKey>{
  LogicalKeyboardKey.shiftLeft,
  LogicalKeyboardKey.shiftRight,
  LogicalKeyboardKey.controlLeft,
  LogicalKeyboardKey.controlRight,
  LogicalKeyboardKey.altLeft,
  LogicalKeyboardKey.altRight,
  LogicalKeyboardKey.metaLeft,
  LogicalKeyboardKey.metaRight,
  LogicalKeyboardKey.capsLock,
  LogicalKeyboardKey.numLock,
  LogicalKeyboardKey.scrollLock,
  LogicalKeyboardKey.fn,
};

/// Whether a non-modifier key is held down right now, i.e. whether the
/// current action (opening a menu) was triggered from the keyboard.
bool _keyboardActive() => HardwareKeyboard.instance.logicalKeysPressed.any(
  (k) => !_modifierKeys.contains(k),
);

String? _plainText(Widget widget) {
  if (widget is Text) return widget.data ?? widget.textSpan?.toPlainText();
  if (widget is RichText) return widget.text.toPlainText();
  return null;
}

/// Damped spring curve: overshoots a little and wobbles into place.
double _jelly(double t) => 1 - math.exp(-6.5 * t) * math.cos(12 * t) * (1 - t);

// ------------------------------------------------------------------ root

/// State shared by every list of one menu tree (the root list and its
/// submenus): how to close the whole tree and where focus goes afterwards.
class _MenuRoot {
  MenuController? controller;
  FocusNode? returnFocus;
  FocusNode? listNode;
  bool openedByKeyboard = false;
  RubberMenuExitCallback? onExit;
  RubberMenuShortcutStyle shortcutStyle = RubberMenuShortcutStyle.text;
  RubberColor? color;
  RubberColor? highlightColor;

  /// Gives focus back to where it was before the menu opened (the trigger
  /// when it was opened from the keyboard), if focus is still in the menu.
  void restoreFocus() {
    final list = listNode;
    if (list == null || !list.hasFocus) return;
    final target = returnFocus;
    final usable =
        target != null &&
        target != list &&
        target.canRequestFocus &&
        (target.context?.mounted ?? false) &&
        !target.ancestors.contains(list);
    if (usable) {
      target.requestFocus();
    } else {
      list.unfocus();
    }
  }

  /// Closes the whole menu tree.
  void close() {
    restoreFocus();
    controller?.close();
  }
}

class _MenuRootScope extends InheritedWidget {
  const _MenuRootScope({required this.root, required super.child});

  final _MenuRoot root;

  static _MenuRoot? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_MenuRootScope>()?.root;

  @override
  bool updateShouldNotify(_MenuRootScope oldWidget) => oldWidget.root != root;
}

/// Anchors a rubber menu (a [RubberMenuList] of [children]) to a trigger.
///
/// This is the engine behind [RubberDropdownMenu], [RubberContextMenu] and
/// [RubberMenubarMenu]; use it directly for custom triggers. The panel pops
/// out of the anchor like rubber, a goo blob follows the hovered or
/// keyboard-highlighted entry, ArrowUp/Down/Home/End and type-ahead move it,
/// Enter/Space select, Escape closes, ArrowRight/Left open and close
/// submenus. Selecting an entry closes the whole menu tree. Focus moves into
/// the menu while it is open and returns to where it was (the trigger, when
/// opened from the keyboard) when it closes.
class RubberMenuAnchor extends StatefulWidget {
  const RubberMenuAnchor({
    super.key,
    required this.children,
    this.builder,
    this.child,
    this.controller,
    this.side = RubberSide.bottom,
    this.align = RubberAlign.start,
    this.gap = 6,
    this.width,
    this.minWidth = 180,
    this.color,
    this.highlightColor,
    this.shortcutStyle = RubberMenuShortcutStyle.text,
    this.returnFocus,
    this.onOpen,
    this.onClose,
    this.onKeyboardExit,
    this.consumeOutsideTaps = false,
    this.useRootOverlay = false,
    this.semanticLabel,
  });

  /// Menu entries: [RubberMenuItem], [RubberMenuCheckboxItem],
  /// [RubberMenuRadioGroup], [RubberSubmenu], [RubberMenuLabel],
  /// [RubberMenuSeparator], [RubberMenuGroup] or any widget.
  final List<Widget> children;

  /// Builds the trigger; call `controller.toggle()` / `controller.open()`.
  final RawMenuAnchorChildBuilder? builder;
  final Widget? child;
  final MenuController? controller;
  final RubberSide side;
  final RubberAlign align;
  final double gap;

  /// Fixed panel width; otherwise it sizes to its widest entry.
  final double? width;
  final double minWidth;

  /// Rubber of the panel (defaults to the theme's surface).
  final RubberColor? color;

  /// Rubber of the highlight blob (defaults to the theme's secondary).
  final RubberColor? highlightColor;
  final RubberMenuShortcutStyle shortcutStyle;

  /// Where focus goes when the menu is closed from the keyboard or by
  /// selecting an entry. Defaults to whatever had focus when it opened.
  final FocusNode? returnFocus;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  /// See [RubberMenuExitCallback].
  final RubberMenuExitCallback? onKeyboardExit;
  final bool consumeOutsideTaps;
  final bool useRootOverlay;
  final String? semanticLabel;

  @override
  State<RubberMenuAnchor> createState() => _RubberMenuAnchorState();
}

class _RubberMenuAnchorState extends State<RubberMenuAnchor> {
  final _MenuRoot _root = _MenuRoot();
  MenuController? _internal;

  MenuController get _controller =>
      widget.controller ?? (_internal ??= MenuController());

  void _handleOpen() {
    _root
      ..openedByKeyboard = _keyboardActive()
      ..returnFocus = widget.returnFocus ?? FocusManager.instance.primaryFocus;
    widget.onOpen?.call();
  }

  @override
  Widget build(BuildContext context) {
    _root
      ..controller = _controller
      ..onExit = widget.onKeyboardExit
      ..shortcutStyle = widget.shortcutStyle
      ..color = widget.color
      ..highlightColor = widget.highlightColor;
    return RubberAnchor(
      controller: _controller,
      side: widget.side,
      align: widget.align,
      gap: widget.gap,
      consumeOutsideTaps: widget.consumeOutsideTaps,
      useRootOverlay: widget.useRootOverlay,
      onOpen: _handleOpen,
      onClose: widget.onClose,
      builder: widget.builder,
      overlayBuilder: (context, controller) => _MenuRootScope(
        root: _root,
        child: RubberMenuList(
          width: widget.width,
          minWidth: widget.minWidth,
          semanticLabel: widget.semanticLabel,
          children: widget.children,
        ),
      ),
      child: widget.child,
    );
  }
}

// ------------------------------------------------------------------ list

/// A rubber menu panel: wraps menu entries in a [RubberPanel] and highlights
/// the hovered / keyboard-focused entry with ONE [RubberIndicator] blob that
/// slides between entries like goo.
///
/// Normally built for you by [RubberMenuAnchor] (and the dropdown, context
/// menu and menubar on top of it); it can also be placed inline as a static
/// menu. Keyboard: ArrowUp/Down, Home/End, type-ahead, Enter/Space to
/// select, ArrowRight/Left for submenus, Escape/Tab to close.
class RubberMenuList extends StatefulWidget {
  const RubberMenuList({
    super.key,
    required this.children,
    this.width,
    this.minWidth = 180,
    this.color,
    this.highlightColor,
    this.shortcutStyle,
    this.padding = const EdgeInsets.all(5),
    this.autofocus,
    this.semanticLabel,
  });

  final List<Widget> children;

  /// Fixed width; otherwise the panel sizes to its widest entry.
  final double? width;
  final double minWidth;

  /// Rubber of the panel. Defaults to the theme's surface.
  final RubberColor? color;

  /// Rubber of the highlight blob. Defaults to the theme's secondary
  /// (destructive entries turn it cherry).
  final RubberColor? highlightColor;
  final RubberMenuShortcutStyle? shortcutStyle;
  final EdgeInsetsGeometry padding;

  /// Take keyboard focus when shown. Defaults to true inside a menu anchor
  /// (and for submenus opened from the keyboard).
  final bool? autofocus;
  final String? semanticLabel;

  @override
  State<RubberMenuList> createState() => _RubberMenuListState();
}

class _RubberMenuListState extends State<RubberMenuList> {
  final FocusNode _node = FocusNode(debugLabel: 'RubberMenuList');
  final ScrollController _scroll = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final RubberController _blob = RubberController();
  final Set<_MenuEntryState> _entries = <_MenuEntryState>{};
  _MenuEntryState? _highlight;
  Timer? _graceTimer;
  Timer? _searchTimer;
  String _search = '';
  bool _initialized = false;
  _MenuRoot? _root;
  _SubmenuLink? _link;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _root = _MenuRootScope.maybeOf(context);
    if (_initialized) return;
    _initialized = true;
    _link = _SubmenuLink.maybeOf(context);
    _link?.trigger._childList = this;
    if (_link == null) _root?.listNode = _node;
    final keyboard = _link?.keyboard ?? _root?.openedByKeyboard ?? false;
    if (widget.autofocus ?? (_link != null ? keyboard : _root != null)) {
      _node.requestFocus();
    }
    if (keyboard) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && _highlight == null) _step(1);
      });
    }
  }

  @override
  void dispose() {
    _graceTimer?.cancel();
    _searchTimer?.cancel();
    if (_link?.trigger._childList == this) _link!.trigger._childList = null;
    if (_root?.listNode == _node) _root!.listNode = null;
    _node.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _register(_MenuEntryState entry) => _entries.add(entry);

  void _unregister(_MenuEntryState entry) {
    _entries.remove(entry);
    // No setState: this runs while the tree is being torn down.
    if (_highlight == entry) _highlight = null;
  }

  /// Enabled entries in visual order (top to bottom).
  List<_MenuEntryState> _ordered() {
    final placed = <(_MenuEntryState, Offset)>[];
    for (final entry in _entries) {
      if (!entry.mounted || !entry.entryEnabled) continue;
      final box = entry.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      placed.add((entry, box.localToGlobal(Offset.zero)));
    }
    placed.sort((a, b) {
      final dy = a.$2.dy.compareTo(b.$2.dy);
      return dy != 0 ? dy : a.$2.dx.compareTo(b.$2.dx);
    });
    return [for (final p in placed) p.$1];
  }

  void _setHighlight(_MenuEntryState? entry, {required bool pointer}) {
    if (entry != null && !entry.entryEnabled) entry = null;
    if (_highlight != entry) setState(() => _highlight = entry);
    _closeSubmenusExcept(entry, pointer: pointer);
  }

  /// Closes open submenus of this list except [keep]. Pointer moves get a
  /// short grace period so the pointer can travel diagonally to a submenu.
  void _closeSubmenusExcept(_MenuEntryState? keep, {required bool pointer}) {
    final open = <_RubberSubmenuState>[];
    for (final entry in _entries) {
      if (entry is! _RubberSubmenuState || entry == keep) continue;
      entry.cancelScheduledOpen();
      if (entry.isOpen) open.add(entry);
    }
    if (open.isEmpty) {
      if (keep is _RubberSubmenuState) {
        _graceTimer?.cancel();
        _graceTimer = null;
      }
      return;
    }
    _graceTimer?.cancel();
    _graceTimer = null;
    if (!pointer) {
      for (final s in open) {
        s.closeSubmenu();
      }
      return;
    }
    _graceTimer = Timer(const Duration(milliseconds: 300), () {
      _graceTimer = null;
      if (!mounted) return;
      for (final s in open) {
        if (s.mounted && _highlight != s) s.closeSubmenu();
      }
    });
  }

  void _pointerHover(_MenuEntryState entry) {
    if (!_node.hasPrimaryFocus && _root != null) _node.requestFocus();
    if (!entry.entryEnabled) {
      if (_highlight != null) _setHighlight(null, pointer: true);
      return;
    }
    if (_highlight == entry) {
      if (entry is _RubberSubmenuState) entry.scheduleOpen();
      return;
    }
    _setHighlight(entry, pointer: true);
    if (entry is _RubberSubmenuState) entry.scheduleOpen();
  }

  void _pointerExit(_MenuEntryState entry) {
    if (_highlight != entry) return;
    if (entry is _RubberSubmenuState) {
      if (entry.isOpen) return; // stays lit while its submenu is open
      entry.cancelScheduledOpen();
    }
    setState(() => _highlight = null);
  }

  void _pointerDown(_MenuEntryState entry, Offset local) {
    if (!entry.entryEnabled) return;
    if (_highlight != entry) _setHighlight(entry, pointer: true);
    _blob.poke(local, 0.7);
  }

  /// The pointer reached the panel of [trigger]'s submenu: keep it open.
  void _childPanelEntered(_RubberSubmenuState trigger) {
    _graceTimer?.cancel();
    _graceTimer = null;
    if (mounted && trigger.mounted && _highlight != trigger) {
      setState(() => _highlight = trigger);
    }
  }

  void _activate(_MenuEntryState entry, {required bool keyboard}) {
    if (!entry.entryEnabled) return;
    if (_highlight != entry) _setHighlight(entry, pointer: !keyboard);
    _blob.jiggle(0.7);
    entry.entryActivate(keyboard: keyboard);
  }

  void _step(int delta) {
    final items = _ordered();
    if (items.isEmpty) return;
    final i = _highlight == null ? -1 : items.indexOf(_highlight!);
    final next = i < 0
        ? (delta > 0 ? 0 : items.length - 1)
        : (i + delta) % items.length;
    _moveTo(items[next]);
  }

  void _moveTo(_MenuEntryState entry) {
    _setHighlight(entry, pointer: false);
    _reveal(entry);
  }

  /// Scrolls a long menu so [entry] is visible.
  void _reveal(_MenuEntryState entry) {
    if (!_scroll.hasClients) return;
    final viewport = _viewportKey.currentContext?.findRenderObject();
    final box = entry.context.findRenderObject();
    if (viewport is! RenderBox ||
        box is! RenderBox ||
        !viewport.hasSize ||
        !box.hasSize) {
      return;
    }
    final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
    final bottom = top + box.size.height;
    final position = _scroll.position;
    var target = position.pixels;
    if (top < 0) {
      target += top - 5;
    } else if (bottom > viewport.size.height) {
      target += bottom - viewport.size.height + 5;
    } else {
      return;
    }
    _scroll.jumpTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  /// Focus arrives from the parent list (ArrowRight / Enter on the trigger).
  void _enterFromParent() {
    _node.requestFocus();
    if (_highlight == null) _step(1);
  }

  /// ArrowLeft in a submenu: close it and go back to the trigger.
  void _backToParent() {
    final link = _link!;
    final parent = link.parent;
    final trigger = link.trigger;
    if (parent.mounted) {
      parent._node.requestFocus();
      if (trigger.mounted) parent._setHighlight(trigger, pointer: false);
    }
    if (trigger.mounted) trigger.closeSubmenu();
  }

  void _typeAhead(String character) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 800), () {
      _search = '';
      _searchTimer = null;
    });
    _search += character.toLowerCase();
    var query = _search;
    // Pressing the same letter again cycles through the entries with it.
    if (query.length > 1 && query.split('').every((c) => c == query[0])) {
      query = query[0];
    }
    final items = _ordered();
    if (items.isEmpty) return;
    final current = _highlight == null ? -1 : items.indexOf(_highlight!);
    final from = current < 0 ? 0 : current + (query.length == 1 ? 1 : 0);
    for (var k = 0; k < items.length; k++) {
      final entry = items[(from + k) % items.length];
      final text = entry.entryText?.trimLeft().toLowerCase();
      if (text != null && text.startsWith(query)) {
        _moveTo(entry);
        return;
      }
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      _step(1);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _step(-1);
    } else if (key == LogicalKeyboardKey.home ||
        key == LogicalKeyboardKey.pageUp) {
      final items = _ordered();
      if (items.isNotEmpty) _moveTo(items.first);
    } else if (key == LogicalKeyboardKey.end ||
        key == LogicalKeyboardKey.pageDown) {
      final items = _ordered();
      if (items.isNotEmpty) _moveTo(items.last);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      final h = _highlight;
      if (h is _RubberSubmenuState && h.entryEnabled) {
        h.openSubmenu(keyboard: true);
      } else {
        _root?.onExit?.call(TraversalDirection.right);
      }
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      if (_link != null) {
        _backToParent();
      } else {
        _root?.onExit?.call(TraversalDirection.left);
      }
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.tab) {
      if (_root == null) return KeyEventResult.ignored;
      _root!.close();
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        (key == LogicalKeyboardKey.space && _search.isEmpty)) {
      final h = _highlight;
      if (h != null && event is KeyDownEvent) _activate(h, keyboard: true);
    } else {
      final ch = event.character;
      final hw = HardwareKeyboard.instance;
      if (ch == null ||
          ch.isEmpty ||
          ch.codeUnitAt(0) < 0x20 ||
          ch.codeUnitAt(0) == 0x7f) {
        return KeyEventResult.ignored;
      }
      if (hw.isControlPressed || hw.isMetaPressed || hw.isAltPressed) {
        return KeyEventResult.ignored;
      }
      _typeAhead(ch);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final root = _root;
    final panelColor = widget.color ?? root?.color ?? theme.surface;
    final baseHighlight =
        widget.highlightColor ?? root?.highlightColor ?? theme.secondary;
    final style =
        widget.shortcutStyle ??
        root?.shortcutStyle ??
        RubberMenuShortcutStyle.text;
    final destructive = _highlight?.entryDestructive ?? false;
    final blobColor = destructive ? theme.destructive : baseHighlight;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const _SettlePing(), ...widget.children],
    );
    content = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: destructive ? 1 : 0),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      builder: (context, t, child) => RubberIndicator(
        active: _highlight,
        color: RubberColor.lerp(baseHighlight, theme.destructive, t),
        texture: RubberTexture.none,
        borderRadius: math.max(6.0, theme.radius * 0.6),
        elevation: 0.5,
        stiffness: 420,
        lag: 0.42,
        controller: _blob,
        child: child!,
      ),
      child: content,
    );
    content = _MenuListScope(
      list: this,
      highlight: _highlight,
      highlightColor: blobColor,
      shortcutStyle: style,
      child: content,
    );
    content = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(scrollbars: false, overscroll: false),
      child: SingleChildScrollView(
        key: _viewportKey,
        controller: _scroll,
        padding: widget.padding,
        child: content,
      ),
    );
    if (widget.width == null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(minWidth: widget.minWidth),
        child: IntrinsicWidth(child: content),
      );
    }
    Widget panel = RubberPanel(
      width: widget.width,
      padding: EdgeInsets.zero,
      color: panelColor,
      child: content,
    );
    final link = _link;
    if (link != null) {
      panel = MouseRegion(
        onEnter: (_) => link.parent._childPanelEntered(link.trigger),
        child: panel,
      );
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: Focus(focusNode: _node, onKeyEvent: _onKey, child: panel),
    );
  }
}

class _MenuListScope extends InheritedWidget {
  const _MenuListScope({
    required this.list,
    required this.highlight,
    required this.highlightColor,
    required this.shortcutStyle,
    required super.child,
  });

  final _RubberMenuListState list;
  final _MenuEntryState? highlight;
  final RubberColor highlightColor;
  final RubberMenuShortcutStyle shortcutStyle;

  static _MenuListScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MenuListScope>();

  @override
  bool updateShouldNotify(_MenuListScope oldWidget) =>
      oldWidget.list != list ||
      oldWidget.highlight != highlight ||
      oldWidget.highlightColor != highlightColor ||
      oldWidget.shortcutStyle != shortcutStyle;
}

/// Connects a submenu's list to the list (and entry) it was opened from.
class _SubmenuLink extends InheritedWidget {
  const _SubmenuLink({
    required this.parent,
    required this.trigger,
    required this.keyboard,
    required super.child,
  });

  final _RubberMenuListState parent;
  final _RubberSubmenuState trigger;
  final bool keyboard;

  static _SubmenuLink? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_SubmenuLink>();

  @override
  bool updateShouldNotify(_SubmenuLink oldWidget) => false;
}

// --------------------------------------------------------------- entries

/// An entry that registers with the enclosing [RubberMenuList] so it can be
/// highlighted, traversed with the keyboard and activated.
mixin _MenuEntryState<T extends StatefulWidget> on State<T> {
  _RubberMenuListState? _list;

  bool get entryEnabled;
  bool get entryDestructive => false;
  String? get entryText;
  void entryActivate({required bool keyboard});

  void _closeMenu() => _MenuRootScope.maybeOf(context)?.close();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final list = _MenuListScope.maybeOf(context)?.list;
    if (list != _list) {
      _list?._unregister(this);
      _list = list;
      _list?._register(this);
    }
  }

  @override
  void dispose() {
    _list?._unregister(this);
    _list = null;
    super.dispose();
  }
}

/// The visual row shared by every menu entry: leading slot, label,
/// shortcut / trailing, text color that follows the highlight blob.
class _MenuItemFrame extends StatelessWidget {
  const _MenuItemFrame({
    required this.entry,
    required this.child,
    required this.enabled,
    this.destructive = false,
    this.leading,
    this.reserveLeading = false,
    this.shortcut,
    this.trailing,
    this.checked,
    this.mixed = false,
    this.radio = false,
    this.expanded,
  });

  final _MenuEntryState entry;
  final Widget child;
  final bool enabled;
  final bool destructive;
  final Widget? leading;
  final bool reserveLeading;
  final String? shortcut;
  final Widget? trailing;
  final bool? checked;
  final bool mixed;
  final bool radio;
  final bool? expanded;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final scope = _MenuListScope.maybeOf(context);
    final list = scope?.list;
    final highlighted = scope != null && scope.highlight == entry;
    final base = DefaultTextStyle.of(context).style.color ?? theme.foreground;
    final ink = destructive
        ? (theme.glow ? theme.destructive.colors.first : theme.destructive.deep)
        : base;
    final color = highlighted ? scope.highlightColor.on : ink;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final tail = <Widget>[
      if (shortcut != null)
        _MenuShortcut(
          shortcut!,
          style: scope?.shortcutStyle ?? RubberMenuShortcutStyle.text,
        ),
      if (shortcut != null && trailing != null) const SizedBox(width: 8),
      ?trailing,
    ];
    Widget row = Row(
      children: [
        if (leading != null || reserveLeading) ...[
          SizedBox(width: 16, child: Center(child: leading)),
          const SizedBox(width: 10),
        ],
        Expanded(child: child),
        if (tail.isNotEmpty) ...[const SizedBox(width: 20), ...tail],
      ],
    );
    row = TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 140),
      builder: (context, c, child) => DefaultTextStyle.merge(
        style: TextStyle(
          color: c,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: 1.35,
        ),
        child: IconTheme.merge(
          data: IconThemeData(color: c, size: 16),
          child: child!,
        ),
      ),
      child: row,
    );
    row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 34),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: row,
      ),
    );
    row = RubberIndicatorTarget(
      id: entry,
      child: RubberFade(opacity: enabled ? 1 : 0.5, child: row),
    );

    void tap() {
      if (list != null) {
        list._activate(entry, keyboard: false);
      } else {
        entry.entryActivate(keyboard: false);
      }
    }

    row = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapDown: enabled && list != null
          ? (d) => list._pointerDown(entry, d.localPosition)
          : null,
      onTap: enabled ? tap : null,
      child: row,
    );
    row = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onHover: list == null ? null : (_) => list._pointerHover(entry),
      onExit: list == null ? null : (_) => list._pointerExit(entry),
      child: row,
    );
    return Semantics(
      button: checked == null,
      enabled: enabled,
      checked: checked,
      mixed: mixed ? true : null,
      inMutuallyExclusiveGroup: radio ? true : null,
      expanded: expanded,
      onTap: enabled ? tap : null,
      child: row,
    );
  }
}

/// A menu entry that runs [onSelected] and closes the menu.
///
/// ```dart
/// RubberMenuItem(
///   leading: const RubberIcon(RubberIcons.user),
///   shortcut: '⇧⌘P',
///   onSelected: () {},
///   child: const Text('Profile'),
/// )
/// ```
class RubberMenuItem extends StatefulWidget {
  const RubberMenuItem({
    super.key,
    required this.child,
    this.onSelected,
    this.leading,
    this.shortcut,
    this.trailing,
    this.enabled = true,
    this.destructive = false,
    this.closeOnSelect = true,
    this.inset = false,
    this.textValue,
  });

  /// The label.
  final Widget child;
  final VoidCallback? onSelected;

  /// Icon before the label (16 px slot).
  final Widget? leading;

  /// Keyboard shortcut hint, e.g. `⇧⌘P` or `Ctrl+K`. Drawn as muted text or
  /// keycaps depending on the menu's [RubberMenuShortcutStyle].
  final String? shortcut;

  /// Anything else at the end of the row.
  final Widget? trailing;

  /// Disabled entries are dimmed, skipped by the keyboard and not selectable.
  final bool enabled;

  /// Cherry text, and the highlight blob turns cherry over it.
  final bool destructive;

  /// Close the whole menu when selected.
  final bool closeOnSelect;

  /// Indent the label as if there were a leading icon.
  final bool inset;

  /// Text used for type-ahead; defaults to the label's text.
  final String? textValue;

  @override
  State<RubberMenuItem> createState() => _RubberMenuItemState();
}

class _RubberMenuItemState extends State<RubberMenuItem>
    with _MenuEntryState<RubberMenuItem> {
  @override
  bool get entryEnabled => widget.enabled;

  @override
  bool get entryDestructive => widget.destructive;

  @override
  String? get entryText => widget.textValue ?? _plainText(widget.child);

  @override
  void entryActivate({required bool keyboard}) {
    if (!widget.enabled) return;
    if (widget.closeOnSelect) _closeMenu();
    widget.onSelected?.call();
  }

  @override
  Widget build(BuildContext context) {
    return _MenuItemFrame(
      entry: this,
      enabled: widget.enabled,
      destructive: widget.destructive,
      leading: widget.leading,
      reserveLeading: widget.inset,
      shortcut: widget.shortcut,
      trailing: widget.trailing,
      child: widget.child,
    );
  }
}

/// A menu entry with a check mark that pops in when [value] is true.
///
/// [value] null shows a dash (mixed). Stays open when toggled unless
/// [closeOnSelect].
class RubberMenuCheckboxItem extends StatefulWidget {
  const RubberMenuCheckboxItem({
    super.key,
    required this.value,
    required this.onChanged,
    required this.child,
    this.shortcut,
    this.trailing,
    this.enabled = true,
    this.closeOnSelect = false,
    this.textValue,
  });

  final bool? value;

  /// Null disables the entry.
  final ValueChanged<bool>? onChanged;
  final Widget child;
  final String? shortcut;
  final Widget? trailing;
  final bool enabled;
  final bool closeOnSelect;
  final String? textValue;

  @override
  State<RubberMenuCheckboxItem> createState() => _RubberMenuCheckboxItemState();
}

class _RubberMenuCheckboxItemState extends State<RubberMenuCheckboxItem>
    with _MenuEntryState<RubberMenuCheckboxItem> {
  @override
  bool get entryEnabled => widget.enabled && widget.onChanged != null;

  @override
  String? get entryText => widget.textValue ?? _plainText(widget.child);

  @override
  void entryActivate({required bool keyboard}) {
    if (!entryEnabled) return;
    if (widget.closeOnSelect) _closeMenu();
    widget.onChanged!(!(widget.value ?? false));
  }

  @override
  Widget build(BuildContext context) {
    return _MenuItemFrame(
      entry: this,
      enabled: entryEnabled,
      leading: _MenuCheck(value: widget.value),
      shortcut: widget.shortcut,
      trailing: widget.trailing,
      checked: widget.value ?? false,
      mixed: widget.value == null,
      child: widget.child,
    );
  }
}

/// A set of [RubberMenuRadioItem]s of which one is selected.
class RubberMenuRadioGroup<T> extends StatelessWidget {
  const RubberMenuRadioGroup({
    super.key,
    required this.value,
    required this.onChanged,
    required this.children,
  });

  final T? value;

  /// Null disables every item of the group.
  final ValueChanged<T>? onChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return _MenuRadioScope<T>(
      value: value,
      onChanged: onChanged,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _MenuRadioScope<T> extends InheritedWidget {
  const _MenuRadioScope({
    required this.value,
    required this.onChanged,
    required super.child,
  });

  final T? value;
  final ValueChanged<T>? onChanged;

  @override
  bool updateShouldNotify(_MenuRadioScope<T> oldWidget) =>
      oldWidget.value != value || oldWidget.onChanged != onChanged;
}

/// One choice of a [RubberMenuRadioGroup]: a rubber dot pops in when selected.
class RubberMenuRadioItem<T> extends StatefulWidget {
  const RubberMenuRadioItem({
    super.key,
    required this.value,
    required this.child,
    this.shortcut,
    this.enabled = true,
    this.closeOnSelect = false,
    this.textValue,
  });

  final T value;
  final Widget child;
  final String? shortcut;
  final bool enabled;
  final bool closeOnSelect;
  final String? textValue;

  @override
  State<RubberMenuRadioItem<T>> createState() => _RubberMenuRadioItemState<T>();
}

class _RubberMenuRadioItemState<T> extends State<RubberMenuRadioItem<T>>
    with _MenuEntryState<RubberMenuRadioItem<T>> {
  _MenuRadioScope<T>? _group;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _group = context.dependOnInheritedWidgetOfExactType<_MenuRadioScope<T>>();
    assert(
      _group != null,
      'RubberMenuRadioItem<$T> must be inside a RubberMenuRadioGroup<$T>.',
    );
  }

  bool get _selected => _group?.value == widget.value;

  @override
  bool get entryEnabled => widget.enabled && _group?.onChanged != null;

  @override
  String? get entryText => widget.textValue ?? _plainText(widget.child);

  @override
  void entryActivate({required bool keyboard}) {
    if (!entryEnabled) return;
    if (widget.closeOnSelect) _closeMenu();
    _group!.onChanged!(widget.value);
  }

  @override
  Widget build(BuildContext context) {
    return _MenuItemFrame(
      entry: this,
      enabled: entryEnabled,
      leading: _MenuRadioDot(selected: _selected),
      shortcut: widget.shortcut,
      checked: _selected,
      radio: true,
      child: widget.child,
    );
  }
}

/// A small bold heading inside a menu ("My Account").
class RubberMenuLabel extends StatelessWidget {
  const RubberMenuLabel({super.key, required this.child, this.inset = false});

  final Widget child;

  /// Indent to line up with entries that have a leading icon.
  final bool inset;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset ? 36 : 10, 7, 10, 5),
        child: DefaultTextStyle.merge(
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Groups related menu entries (purely structural).
class RubberMenuGroup extends StatelessWidget {
  const RubberMenuGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// A groove pressed into the menu panel. Like a taut rubber cord it twangs
/// where the pointer crosses it.
class RubberMenuSeparator extends StatefulWidget {
  const RubberMenuSeparator({super.key});

  @override
  State<RubberMenuSeparator> createState() => _RubberMenuSeparatorState();
}

class _RubberMenuSeparatorState extends State<RubberMenuSeparator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  double _at = 0.5;
  double _direction = 1;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pluck(PointerEnterEvent event) {
    final size = context.size;
    if (size == null || size.width <= 0) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    if (_c.isAnimating && _c.value < 0.25) return;
    setState(() {
      _at = (event.localPosition.dx / size.width).clamp(0.0, 1.0);
      _direction = event.delta.dy == 0 ? 1 : event.delta.dy.sign;
    });
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final panel = theme.surface;
    return MouseRegion(
      onEnter: _pluck,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        child: CustomPaint(
          painter: _GroovePainter(
            anim: _c,
            at: _at,
            direction: _direction,
            shade: theme.glow
                ? const Color(0xB3000000)
                : panel.deep.withValues(alpha: 0.28),
            light: theme.glow
                ? panel.rim.withValues(alpha: 0.14)
                : const Color(0xE6FFFFFF),
          ),
          child: const SizedBox(height: 8),
        ),
      ),
    );
  }
}

class _GroovePainter extends CustomPainter {
  _GroovePainter({
    required this.anim,
    required this.at,
    required this.direction,
    required this.shade,
    required this.light,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final double at;
  final double direction;
  final Color shade;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final length = size.width;
    if (length <= 0) return;
    final mid = size.height / 2;
    final t = anim.value;
    final amp = anim.isAnimating
        ? 2.6 * direction * math.exp(-4.5 * t) * math.cos(t * 30) * (1 - t)
        : 0.0;
    final x0 = at * length;
    final sigma = math.min(60.0, length * 0.3);

    Path line(double offset) {
      final p = Path();
      final steps = math.max(2, (length / 6).ceil());
      for (var i = 0; i <= steps; i++) {
        final x = length * i / steps;
        final y = mid + offset + amp * math.exp(-math.pow((x - x0) / sigma, 2));
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      return p;
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      line(-0.4),
      paint
        ..strokeWidth = 1.5
        ..color = shade,
    );
    canvas.drawPath(
      line(1.2),
      paint
        ..strokeWidth = 1.0
        ..color = light,
    );
  }

  @override
  bool shouldRepaint(_GroovePainter old) =>
      old.shade != shade ||
      old.light != light ||
      old.at != at ||
      old.direction != direction;
}

/// An entry that opens a nested menu to its side.
///
/// Opens on hover (after a short delay), click, ArrowRight, Enter or Space;
/// ArrowLeft closes it again. The pointer may cut diagonally across other
/// entries on its way into the submenu without closing it.
class RubberSubmenu extends StatefulWidget {
  const RubberSubmenu({
    super.key,
    required this.label,
    required this.children,
    this.leading,
    this.enabled = true,
    this.inset = false,
    this.width,
    this.minWidth = 160,
    this.textValue,
  });

  final Widget label;

  /// Entries of the nested menu.
  final List<Widget> children;
  final Widget? leading;
  final bool enabled;
  final bool inset;

  /// Width of the nested panel; otherwise it sizes to its content.
  final double? width;
  final double minWidth;
  final String? textValue;

  @override
  State<RubberSubmenu> createState() => _RubberSubmenuState();
}

class _RubberSubmenuState extends State<RubberSubmenu>
    with _MenuEntryState<RubberSubmenu> {
  final MenuController _controller = MenuController();
  Timer? _openTimer;
  bool _keyboardOpen = false;
  _RubberMenuListState? _childList;

  bool get isOpen => _controller.isOpen;

  @override
  bool get entryEnabled => widget.enabled;

  @override
  String? get entryText => widget.textValue ?? _plainText(widget.label);

  @override
  void entryActivate({required bool keyboard}) =>
      openSubmenu(keyboard: keyboard);

  void openSubmenu({required bool keyboard}) {
    cancelScheduledOpen();
    if (!widget.enabled || !mounted) return;
    if (_controller.isOpen) {
      if (keyboard) _childList?._enterFromParent();
      return;
    }
    _keyboardOpen = keyboard;
    _controller.open();
  }

  void scheduleOpen() {
    if (!widget.enabled || _controller.isOpen || _openTimer != null) return;
    _openTimer = Timer(const Duration(milliseconds: 110), () {
      _openTimer = null;
      if (mounted && _list?._highlight == this) openSubmenu(keyboard: false);
    });
  }

  void cancelScheduledOpen() {
    _openTimer?.cancel();
    _openTimer = null;
  }

  void closeSubmenu() {
    cancelScheduledOpen();
    if (_controller.isOpen) _controller.close();
  }

  @override
  void dispose() {
    _openTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return RubberAnchor(
      controller: _controller,
      side: RubberSide.right,
      align: RubberAlign.start,
      gap: 8,
      overlayBuilder: (context, controller) {
        Widget menu = RubberMenuList(
          width: widget.width,
          minWidth: widget.minWidth,
          color: list?.widget.color,
          highlightColor: list?.widget.highlightColor,
          shortcutStyle: list?.widget.shortcutStyle,
          children: widget.children,
        );
        if (list != null) {
          menu = _SubmenuLink(
            parent: list,
            trigger: this,
            keyboard: _keyboardOpen,
            child: menu,
          );
        }
        // Line the first entry up with the trigger.
        return Transform.translate(offset: const Offset(0, -5), child: menu);
      },
      builder: (context, controller, _) => _MenuItemFrame(
        entry: this,
        enabled: widget.enabled,
        leading: widget.leading,
        reserveLeading: widget.inset,
        expanded: controller.isOpen,
        trailing: const RubberIcon(RubberIcons.chevronRight, size: 15),
        child: widget.label,
      ),
    );
  }
}

// -------------------------------------------------------------- pieces

/// Repaints every frame while the panel pops open. The highlight blob
/// measures its target whenever its subtree paints; the pop scales the
/// whole panel, so this makes it re-measure until the pop has settled.
class _SettlePing extends StatefulWidget {
  const _SettlePing();

  @override
  State<_SettlePing> createState() => _SettlePingState();
}

class _SettlePingState extends State<_SettlePing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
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

/// Splits `⇧⌘P` into `⇧`, `⌘`, `P` and `Ctrl+Shift+K` into its parts.
List<String> _splitKeys(String shortcut) {
  if (shortcut.length > 1 && shortcut.contains('+')) {
    return [
      for (final p in shortcut.split('+'))
        if (p.trim().isNotEmpty) p.trim(),
    ];
  }
  const symbols = {0x2318, 0x21E7, 0x2325, 0x2303, 0x238B, 0x232B, 0x21B5};
  final keys = <String>[];
  final buffer = StringBuffer();
  for (final rune in shortcut.runes) {
    if (symbols.contains(rune)) {
      if (buffer.isNotEmpty) {
        keys.add(buffer.toString());
        buffer.clear();
      }
      keys.add(String.fromCharCode(rune));
    } else if (rune != 0x20) {
      buffer.writeCharCode(rune);
    }
  }
  if (buffer.isNotEmpty) keys.add(buffer.toString());
  return keys;
}

class _MenuShortcut extends StatelessWidget {
  const _MenuShortcut(this.text, {required this.style});

  final String text;
  final RubberMenuShortcutStyle style;

  @override
  Widget build(BuildContext context) {
    if (style == RubberMenuShortcutStyle.keycaps) {
      return ExcludeSemantics(
        child: RubberKbdGroup(
          keys: [for (final k in _splitKeys(text)) RubberKbd(k)],
          separator: null,
        ),
      );
    }
    final color = DefaultTextStyle.of(context).style.color;
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        letterSpacing: 1.6,
        fontWeight: FontWeight.w500,
        color: color?.withValues(alpha: (color.a * 0.6).clamp(0.0, 1.0)),
      ),
    );
  }
}

/// Check mark of a [RubberMenuCheckboxItem]: pops in with an elastic
/// overshoot and draws itself.
class _MenuCheck extends StatefulWidget {
  const _MenuCheck({required this.value});

  final bool? value;

  @override
  State<_MenuCheck> createState() => _MenuCheckState();
}

class _MenuCheckState extends State<_MenuCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 150),
    value: widget.value != false ? 1 : 0,
  );
  late bool _dash = widget.value == null;

  @override
  void didUpdateWidget(_MenuCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    final instant = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.value == false) {
      instant ? _c.value = 0 : _c.reverse();
    } else {
      _dash = widget.value == null;
      if (instant) {
        _c.value = 1;
      } else if (oldWidget.value == false) {
        _c.forward(from: 0);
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
    final color = IconTheme.of(context).color ?? const Color(0xFF000000);
    return RepaintBoundary(
      child: CustomPaint(
        size: const Size.square(16),
        painter: _CheckPainter(anim: _c, color: color, dash: _dash),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.anim, required this.color, required this.dash})
    : super(repaint: anim);

  final AnimationController anim;
  final Color color;
  final bool dash;

  @override
  void paint(Canvas canvas, Size size) {
    final v = anim.value;
    if (v <= 0.001) return;
    final reversing = anim.status == AnimationStatus.reverse;
    final scale = reversing
        ? 0.5 + 0.5 * v
        : 1 - math.exp(-6 * v) * math.cos(11 * v) * (1 - v) * 0.8;
    final progress = reversing ? 1.0 : ((v - 0.1) / 0.45).clamp(0.0, 1.0);
    final w = size.width;
    canvas.save();
    canvas.translate(w / 2, w / 2);
    canvas.scale(scale);
    canvas.translate(-w / 2, -w / 2);
    final path = dash
        ? (Path()
            ..moveTo(w * 0.25, w * 0.5)
            ..lineTo(w * 0.75, w * 0.5))
        : (Path()
            ..moveTo(w * 0.2, w * 0.53)
            ..lineTo(w * 0.42, w * 0.74)
            ..lineTo(w * 0.82, w * 0.28));
    final drawn = Path();
    var remaining =
        path.computeMetrics().fold<double>(0, (a, m) => a + m.length) *
        progress;
    for (final m in path.computeMetrics()) {
      final len = math.min(remaining, m.length);
      drawn.addPath(m.extractPath(0, len), Offset.zero);
      remaining -= len;
      if (remaining <= 0) break;
    }
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: color.a * (reversing ? v : 1)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.color != color || old.dash != dash || old.anim != anim;
}

/// Dot of a [RubberMenuRadioItem]: a glossy bead that pops in when selected.
class _MenuRadioDot extends StatefulWidget {
  const _MenuRadioDot({required this.selected});

  final bool selected;

  @override
  State<_MenuRadioDot> createState() => _MenuRadioDotState();
}

class _MenuRadioDotState extends State<_MenuRadioDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    reverseDuration: const Duration(milliseconds: 140),
    value: widget.selected ? 1 : 0,
  );

  @override
  void didUpdateWidget(_MenuRadioDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = widget.selected ? 1 : 0;
    } else if (widget.selected) {
      _c.forward(from: 0);
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? const Color(0xFF000000);
    return RepaintBoundary(
      child: CustomPaint(
        size: const Size.square(16),
        painter: _DotPainter(anim: _c, color: color),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter({required this.anim, required this.color}) : super(repaint: anim);

  final AnimationController anim;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = anim.value;
    if (v <= 0.001) return;
    final reversing = anim.status == AnimationStatus.reverse;
    final scale = reversing ? v : _jelly(v) * 1.0;
    final c = size.center(Offset.zero);
    final r = 4.2 * scale;
    // Squash a little while it lands, like a drop of rubber.
    final squash = reversing ? 0.0 : math.exp(-5 * v) * math.sin(14 * v) * 0.25;
    final rect = Rect.fromCenter(
      center: c,
      width: 2 * r * (1 + squash),
      height: 2 * r * (1 - squash),
    );
    canvas.drawOval(
      rect,
      Paint()..color = color.withValues(alpha: color.a * (reversing ? v : 1)),
    );
    canvas.drawCircle(
      c + Offset(-r * 0.32, -r * 0.36),
      r * 0.32,
      Paint()
        ..color = const Color(0x66FFFFFF)
            .withValues(alpha: 0.4 * (reversing ? v : 1)),
    );
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.color != color || old.anim != anim;
}
