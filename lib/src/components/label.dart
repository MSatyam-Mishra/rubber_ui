import 'package:flutter/widgets.dart';

import '../foundation/rubber_theme.dart';

/// A caption for a form control.
///
/// Give it the control's [focusNode] (or an [onTap]) and tapping the label
/// focuses / toggles the control, like an HTML `<label for>`.
class RubberLabel extends StatelessWidget {
  const RubberLabel(
    this.text, {
    super.key,
    this.focusNode,
    this.onTap,
    this.required = false,
    this.disabled = false,
    this.style,
  }) : child = null;

  /// A label with arbitrary content (e.g. an icon and text).
  const RubberLabel.rich({
    super.key,
    required Widget this.child,
    this.focusNode,
    this.onTap,
    this.required = false,
    this.disabled = false,
    this.style,
  }) : text = null;

  final String? text;
  final Widget? child;

  /// Focused when the label is tapped.
  final FocusNode? focusNode;
  final VoidCallback? onTap;

  /// Adds a red asterisk.
  final bool required;
  final bool disabled;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final base = theme.textStyle
        .copyWith(fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.3)
        .merge(style)
        .copyWith(color: disabled ? theme.mutedForeground : null);
    Widget content = text != null ? Text(text!) : child!;
    if (required) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: content),
          const SizedBox(width: 3),
          Text(
            '*',
            style: TextStyle(
              color: theme.destructive.deep,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      );
    }
    content = DefaultTextStyle.merge(style: base, child: content);
    final tap =
        onTap ?? (focusNode != null ? () => focusNode!.requestFocus() : null);
    if (tap == null || disabled) return content;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: content,
      ),
    );
  }
}
