import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/slime_color.dart';
import '../foundation/slime_overlay.dart';
import 'menu.dart';

/// A menu of actions that pops out of a trigger button.
///
/// ```dart
/// SlimeDropdownMenu(
///   builder: (context, controller) => SlimeButton(
///     variant: SlimeButtonVariant.outline,
///     onPressed: controller.toggle,
///     child: const Text('Open'),
///   ),
///   children: [
///     const SlimeMenuLabel(child: Text('My Account')),
///     SlimeMenuItem(shortcut: '⇧⌘P', onSelected: () {}, child: const Text('Profile')),
///     const SlimeMenuSeparator(),
///     SlimeMenuItem(onSelected: () {}, child: const Text('Log out')),
///   ],
/// )
/// ```
///
/// The rubber panel grows out of the trigger, overshoots and wobbles; a goo
/// blob slides after the hovered or keyboard-highlighted entry. ArrowDown on
/// the focused trigger opens it with the first entry highlighted; entries
/// are traversed with the arrow keys or type-ahead, Enter selects, Escape
/// closes and returns focus to the trigger.
class SlimeDropdownMenu extends StatelessWidget {
  const SlimeDropdownMenu({
    super.key,
    required this.builder,
    required this.children,
    this.controller,
    this.side = SlimeSide.bottom,
    this.align = SlimeAlign.start,
    this.gap = 6,
    this.width,
    this.minWidth = 180,
    this.color,
    this.highlightColor,
    this.shortcutStyle = SlimeMenuShortcutStyle.text,
    this.onOpen,
    this.onClose,
    this.semanticLabel,
  });

  /// Builds the trigger; call `controller.toggle()` from it.
  final Widget Function(BuildContext context, MenuController controller) builder;

  /// Menu entries ([SlimeMenuItem], [SlimeMenuCheckboxItem],
  /// [SlimeMenuRadioGroup], [SlimeSubmenu], [SlimeMenuLabel],
  /// [SlimeMenuSeparator], [SlimeMenuGroup]).
  final List<Widget> children;
  final MenuController? controller;
  final SlimeSide side;
  final SlimeAlign align;

  /// Space between the trigger and the panel.
  final double gap;

  /// Fixed panel width; otherwise it sizes to its widest entry.
  final double? width;
  final double minWidth;

  /// Rubber of the panel (defaults to the theme's surface).
  final SlimeColor? color;

  /// Rubber of the highlight blob (defaults to the theme's secondary).
  final SlimeColor? highlightColor;
  final SlimeMenuShortcutStyle shortcutStyle;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SlimeMenuAnchor(
      controller: controller,
      side: side,
      align: align,
      gap: gap,
      width: width,
      minWidth: minWidth,
      color: color,
      highlightColor: highlightColor,
      shortcutStyle: shortcutStyle,
      onOpen: onOpen,
      onClose: onClose,
      semanticLabel: semanticLabel,
      builder: (context, controller, _) => _DropdownTrigger(controller: controller, child: builder(context, controller)),
      children: children,
    );
  }
}

/// Opens the menu with ArrowDown while the trigger has focus.
class _DropdownTrigger extends StatelessWidget {
  const _DropdownTrigger({required this.controller, required this.child});

  final MenuController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.arrowDown && !controller.isOpen) {
          controller.open();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: child,
    );
  }
}
