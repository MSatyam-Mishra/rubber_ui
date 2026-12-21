import 'package:flutter/widgets.dart';

import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_theme.dart';
import 'button.dart';
import 'sonner.dart';

/// Style of a [RubberToast].
enum RubberToastVariant {
  /// Surface rubber.
  normal,

  /// Cherry rubber for errors.
  destructive,
}

/// Where [RubberToast]s appear.
enum RubberToastPosition { topRight, bottomRight }

/// The button of a [RubberToast]. Pressing it also dismisses the toast.
@immutable
class RubberToastAction {
  const RubberToastAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;
}

/// The legacy toast API (shadcn's original `useToast`). Prefer
/// [RubberSonner] for new code.
///
/// Shows one wide, single-column toast at a time (a new one replaces the
/// current one) with a title, description, an optional action button on the
/// right and a close button that appears on hover. It runs on the
/// [RubberSonner] toaster: it pops in with a splat, swipes away toward the
/// screen edge, pauses while hovered and shrinks away when dismissed.
abstract final class RubberToast {
  static Object? _current;

  /// Shows a toast and returns its id.
  static Object show(
    BuildContext context, {
    String? title,
    String? description,
    RubberToastAction? action,
    RubberToastVariant variant = RubberToastVariant.normal,
    Duration duration = const Duration(seconds: 5),
    RubberToastPosition position = RubberToastPosition.bottomRight,
  }) {
    assert(
      title != null || description != null,
      'A toast needs a title or a description.',
    );
    final previous = _current;
    if (previous != null) RubberSonner.dismiss(previous);
    final theme = RubberTheme.of(context);
    final destructive = variant == RubberToastVariant.destructive;
    final id = RubberSonner.custom(
      context,
      width: 420,
      duration: duration,
      color: destructive ? theme.destructive : theme.surface,
      position: position == RubberToastPosition.topRight
          ? RubberSonnerPosition.topRight
          : RubberSonnerPosition.bottomRight,
      builder: (context, dismiss) => _LegacyToast(
        title: title,
        description: description,
        action: action,
        destructive: destructive,
        dismiss: dismiss,
      ),
    );
    _current = id;
    return id;
  }

  /// Dismisses the toast with [id], or the current toast when [id] is null.
  static void dismiss([Object? id]) {
    final target = id ?? _current;
    if (target != null) RubberSonner.dismiss(target);
  }
}

class _LegacyToast extends StatefulWidget {
  const _LegacyToast({
    required this.title,
    required this.description,
    required this.action,
    required this.destructive,
    required this.dismiss,
  });

  final String? title;
  final String? description;
  final RubberToastAction? action;
  final bool destructive;
  final VoidCallback dismiss;

  @override
  State<_LegacyToast> createState() => _LegacyToastState();
}

class _LegacyToastState extends State<_LegacyToast> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final on = DefaultTextStyle.of(context).style.color ?? theme.foreground;
    final action = widget.action;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 40, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.title != null)
                        Text(
                          widget.title!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      if (widget.description != null) ...[
                        if (widget.title != null) const SizedBox(height: 3),
                        Text(
                          widget.description!,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: on.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(width: 14),
                  RubberButton(
                    size: RubberButtonSize.sm,
                    variant: RubberButtonVariant.outline,
                    color: widget.destructive ? theme.destructive : null,
                    onPressed: () {
                      action.onPressed();
                      widget.dismiss();
                    },
                    child: Text(action.label),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: RubberAnimatedFade(
              opacity: _hover ? 1 : 0.35,
              duration: const Duration(milliseconds: 160),
              child: Semantics(
                button: true,
                label: 'Close',
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.dismiss,
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: RubberIcon(
                        RubberIcons.close,
                        size: 14,
                        color: on.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
