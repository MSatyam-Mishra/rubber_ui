import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_color.dart';
import '../foundation/rubber_overlay.dart';
import 'menu.dart';

/// A menu that pops out right under the pointer when [child] is
/// right-clicked (or long-pressed on touch screens).
///
/// ```dart
/// RubberContextMenu(
///   children: [
///     RubberMenuItem(shortcut: '⌘R', onSelected: () {}, child: const Text('Reload')),
///   ],
///   child: const SizedBox(width: 300, height: 150, child: Center(child: Text('Right click here'))),
/// )
/// ```
///
/// Right-clicking somewhere else in the area pops the menu again at the new
/// spot; a primary click in the area or outside closes it. With focus inside
/// the area, the context-menu key or Shift+F10 opens it from the keyboard.
/// Entries behave exactly like a [RubberDropdownMenu]'s.
class RubberContextMenu extends StatefulWidget {
  const RubberContextMenu({
    super.key,
    required this.child,
    required this.children,
    this.controller,
    this.enabled = true,
    this.longPress = true,
    this.width,
    this.minWidth = 210,
    this.color,
    this.highlightColor,
    this.shortcutStyle = RubberMenuShortcutStyle.text,
    this.onOpen,
    this.onClose,
    this.semanticLabel,
  });

  /// The area that reacts to right-clicks.
  final Widget child;

  /// Menu entries ([RubberMenuItem], [RubberMenuCheckboxItem],
  /// [RubberMenuRadioGroup], [RubberSubmenu], [RubberMenuLabel],
  /// [RubberMenuSeparator], [RubberMenuGroup]).
  final List<Widget> children;
  final MenuController? controller;
  final bool enabled;

  /// Open on long-press with touch or stylus.
  final bool longPress;

  /// Fixed panel width; otherwise it sizes to its widest entry.
  final double? width;
  final double minWidth;
  final RubberColor? color;
  final RubberColor? highlightColor;
  final RubberMenuShortcutStyle shortcutStyle;

  /// Called when the menu opens, with the position (local to [child]) it
  /// opened at. Handy to poke the area where it was clicked.
  final ValueChanged<Offset>? onOpen;
  final VoidCallback? onClose;
  final String? semanticLabel;

  @override
  State<RubberContextMenu> createState() => _RubberContextMenuState();
}

class _RubberContextMenuState extends State<RubberContextMenu> {
  static int _browserMenuDisablers = 0;
  MenuController? _internal;

  MenuController get _controller =>
      widget.controller ?? (_internal ??= MenuController());

  @override
  void initState() {
    super.initState();
    // On the web the browser's own context menu would cover ours.
    if (kIsWeb && _browserMenuDisablers++ == 0) {
      BrowserContextMenu.disableContextMenu();
    }
  }

  @override
  void dispose() {
    if (kIsWeb && --_browserMenuDisablers == 0) {
      BrowserContextMenu.enableContextMenu();
    }
    super.dispose();
  }

  void _openAt(Offset position) {
    if (!widget.enabled) return;
    _controller.open(position: position);
    widget.onOpen?.call(position);
  }

  @override
  Widget build(BuildContext context) {
    return RubberMenuAnchor(
      controller: _controller,
      side: RubberSide.bottom,
      align: RubberAlign.start,
      gap: 2,
      width: widget.width,
      minWidth: widget.minWidth,
      color: widget.color,
      highlightColor: widget.highlightColor,
      shortcutStyle: widget.shortcutStyle,
      onClose: widget.onClose,
      semanticLabel: widget.semanticLabel,
      builder: (context, controller, _) => _ContextArea(
        controller: controller,
        enabled: widget.enabled,
        longPress: widget.longPress,
        onOpenAt: _openAt,
        child: widget.child,
      ),
      children: widget.children,
    );
  }
}

class _ContextArea extends StatelessWidget {
  const _ContextArea({
    required this.controller,
    required this.enabled,
    required this.longPress,
    required this.onOpenAt,
    required this.child,
  });

  final MenuController controller;
  final bool enabled;
  final bool longPress;
  final ValueChanged<Offset> onOpenAt;
  final Widget child;

  static const Set<PointerDeviceKind> _touch = {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };

  void _pointerDown(PointerDownEvent event) {
    if (!enabled) return;
    if (event.kind == PointerDeviceKind.mouse &&
        (event.buttons & kSecondaryMouseButton) != 0) {
      onOpenAt(event.localPosition);
    } else if (controller.isOpen) {
      controller.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        if (!enabled || event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        final shiftF10 =
            key == LogicalKeyboardKey.f10 &&
            HardwareKeyboard.instance.isShiftPressed;
        if (key != LogicalKeyboardKey.contextMenu && !shiftF10) {
          return KeyEventResult.ignored;
        }
        final box = context.findRenderObject();
        onOpenAt(
          box is RenderBox && box.hasSize
              ? box.size.center(Offset.zero)
              : Offset.zero,
        );
        return KeyEventResult.handled;
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _pointerDown,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          supportedDevices: _touch,
          onLongPressStart: enabled && longPress
              ? (d) => onOpenAt(d.localPosition)
              : null,
          child: child,
        ),
      ),
    );
  }
}
