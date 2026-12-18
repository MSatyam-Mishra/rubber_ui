import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_color.dart';
import '../foundation/rubber_overlay.dart';
import 'menu.dart';

/// A menu of actions that pops out of a trigger button.
///
/// ```dart
/// RubberDropdownMenu(
///   builder: (context, controller) => RubberButton(
///     variant: RubberButtonVariant.outline,
///     onPressed: controller.toggle,
///     child: const Text('Open'),
///   ),
///   children: [
///     const RubberMenuLabel(child: Text('My Account')),
///     RubberMenuItem(shortcut: '⇧⌘P', onSelected: () {}, child: const Text('Profile')),
///     const RubberMenuSeparator(),
///     RubberMenuItem(onSelected: () {}, child: const Text('Log out')),
///   ],
/// )
/// ```
///
/// The rubber panel grows out of the trigger, overshoots and wobbles; a goo
/// blob slides after the hovered or keyboard-highlighted entry. ArrowDown on
/// the focused trigger opens it with the first entry highlighted; entries
/// are traversed with the arrow keys or type-ahead, Enter selects, Escape
/// closes and returns focus to the trigger.
class RubberDropdownMenu extends StatelessWidget {
  const RubberDropdownMenu({
    super.key,
    required this.builder,
    required this.children,
    this.controller,
    this.side = RubberSide.bottom,
    this.align = RubberAlign.start,
    this.gap = 6,
    this.width,
    this.minWidth = 180,
    this.color,
    this.highlightColor,
    this.shortcutStyle = RubberMenuShortcutStyle.text,
    this.onOpen,
    this.onClose,
    this.semanticLabel,
  });

  /// Builds the trigger; call `controller.toggle()` from it.
  final Widget Function(BuildContext context, MenuController controller)
  builder;

  /// Menu entries ([RubberMenuItem], [RubberMenuCheckboxItem],
  /// [RubberMenuRadioGroup], [RubberSubmenu], [RubberMenuLabel],
  /// [RubberMenuSeparator], [RubberMenuGroup]).
  final List<Widget> children;
  final MenuController? controller;
  final RubberSide side;
  final RubberAlign align;

  /// Space between the trigger and the panel.
  final double gap;

  /// Fixed panel width; otherwise it sizes to its widest entry.
  final double? width;
  final double minWidth;

  /// Rubber of the panel (defaults to the theme's surface).
  final RubberColor? color;

  /// Rubber of the highlight blob (defaults to the theme's secondary).
  final RubberColor? highlightColor;
  final RubberMenuShortcutStyle shortcutStyle;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return RubberMenuAnchor(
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
      builder: (context, controller, _) => _DropdownTrigger(
        controller: controller,
        child: builder(context, controller),
      ),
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
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.arrowDown &&
            !controller.isOpen) {
          controller.open();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: child,
    );
  }
}
