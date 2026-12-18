import 'package:flutter/widgets.dart';

import '../foundation/slime_color.dart';
import '../foundation/slime_overlay.dart';

/// Rich content in a rubber panel that pops out of a trigger.
///
/// ```dart
/// SlimePopover(
///   builder: (context, controller) => SlimeButton(
///     onPressed: controller.toggle,
///     child: const Text('Open popover'),
///   ),
///   content: const Text('Place content for the popover here.'),
/// )
/// ```
///
/// Closes on outside tap and Escape. Focus moves into the panel when it
/// opens so its fields can be used straight away.
class SlimePopover extends StatelessWidget {
  const SlimePopover({
    super.key,
    required this.builder,
    this.content,
    this.contentBuilder,
    this.controller,
    this.side = SlimeSide.bottom,
    this.align = SlimeAlign.center,
    this.gap = 8,
    this.width = 300,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.onOpen,
    this.onClose,
    this.autofocus = true,
  }) : assert(content != null || contentBuilder != null, 'Give content or contentBuilder.');

  /// Builds the trigger; call `controller.toggle()` from it.
  final Widget Function(BuildContext context, MenuController controller) builder;

  /// What goes inside the panel.
  final Widget? content;

  /// Builds the panel content with the popover's controller, so the content
  /// can close it (e.g. a menu of actions). Used instead of [content].
  final Widget Function(BuildContext context, MenuController controller)? contentBuilder;
  final MenuController? controller;
  final SlimeSide side;
  final SlimeAlign align;
  final double gap;

  /// Panel width; null sizes it to the content.
  final double? width;
  final EdgeInsetsGeometry padding;
  final SlimeColor? color;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  /// Move focus into the panel when it opens.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return SlimeAnchor(
      controller: controller,
      side: side,
      align: align,
      gap: gap,
      onOpen: onOpen,
      onClose: onClose,
      builder: (context, controller, _) => builder(context, controller),
      overlayBuilder: (context, controller) => Semantics(
        container: true,
        explicitChildNodes: true,
        child: FocusScope(
          autofocus: autofocus,
          child: SlimePanel(
            width: width,
            color: color,
            padding: padding,
            child: contentBuilder?.call(context, controller) ?? content!,
          ),
        ),
      ),
    );
  }
}
