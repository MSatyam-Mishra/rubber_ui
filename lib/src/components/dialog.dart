import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_layer.dart';
import '../foundation/rubber_theme.dart';
import 'alert_dialog.dart';
import 'button.dart';

/// Shows a modal [RubberDialog] (or any widget) above the current page.
///
/// The dialog drops in, lands with a rubbery squash and bounce, and pops away
/// when closed. Unlike [showRubberAlertDialog] it closes when the barrier is
/// tapped ([barrierDismissible]) and always on Escape.
///
/// Returns the value passed to `Navigator.pop` (null when dismissed).
Future<T?> showRubberDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final theme = RubberTheme.of(context);
  return navigator.push<T>(
    RubberDialogRoute<T>(
      builder: builder,
      themes: themes,
      barrierColor: theme.barrierColor,
      barrierDismissible: barrierDismissible,
      settings: routeSettings,
    ),
  );
}

/// A window overlaid on the page: a header ([title], [description]), a
/// scrollable body ([child]) and footer [actions], with a close (x) button
/// in the corner. Show it with [showRubberDialog].
///
/// The whole dialog is one slab of rubber that splats when it lands. When
/// the body is taller than the screen it scrolls inside the dialog while the
/// header and footer stay put.
class RubberDialog extends StatelessWidget {
  const RubberDialog({
    super.key,
    this.title,
    this.description,
    this.child,
    this.actions = const <Widget>[],
    this.showCloseButton = true,
    this.closeLabel = 'Close',
    this.color,
    this.maxWidth = 480,
    this.padding = const EdgeInsets.fromLTRB(26, 24, 26, 22),
    this.semanticLabel = 'Dialog',
  });

  final Widget? title;
  final Widget? description;

  /// The body. It scrolls when it does not fit.
  final Widget? child;

  /// Footer buttons, aligned to the end. A [RubberDialogClose] closes the
  /// dialog when pressed.
  final List<Widget> actions;

  /// Show the close (x) button in the top-right corner.
  final bool showCloseButton;

  /// Accessibility label of the close button.
  final String closeLabel;

  /// Rubber of the dialog. Defaults to the theme's surface.
  final RubberColor? color;
  final double maxWidth;
  final EdgeInsets padding;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final c = color ?? theme.surface;
    final hasHeader = title != null || description != null;
    final closeGap = showCloseButton ? 34.0 : 0.0;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left,
        padding.top,
        padding.right + closeGap,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            DefaultTextStyle.merge(
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
              child: title!,
            ),
          if (description != null) ...[
            if (title != null) const SizedBox(height: 6),
            DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: c.on.withValues(alpha: 0.72),
              ),
              child: description!,
            ),
          ],
        ],
      ),
    );

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasHeader) header else SizedBox(height: padding.top),
        if (child != null)
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                padding.left,
                hasHeader ? 18 : 0,
                padding.right,
                2,
              ),
              child: RubberContentLayer(child: child),
            ),
          ),
        if (actions.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(
              padding.left,
              22,
              padding.right,
              padding.bottom,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: actions,
            ),
          )
        else
          SizedBox(height: padding.bottom),
      ],
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: semanticLabel,
            child: CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    Navigator.of(context).maybePop(),
              },
              child: FocusScope(
                autofocus: true,
                child: RubberBody(
                  color: c,
                  elevation: 2,
                  borderRadius: theme.radius + 8,
                  squishiness: 0.7,
                  entrance: RubberEntrance.splat,
                  entranceDelay: const Duration(milliseconds: 200),
                  child: Stack(
                    children: [
                      column,
                      if (showCloseButton)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: RubberButton.icon(
                            variant: RubberButtonVariant.ghost,
                            icon: const RubberIcon(RubberIcons.close, size: 16),
                            semanticLabel: closeLabel,
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A [RubberButton] that closes the enclosing dialog (or sheet / drawer)
/// with [result] when pressed.
class RubberDialogClose extends StatelessWidget {
  const RubberDialogClose({
    super.key,
    required this.child,
    this.result,
    this.onPressed,
    this.variant = RubberButtonVariant.secondary,
    this.leading,
    this.autofocus = false,
  });

  final Widget child;

  /// Value the dialog's future completes with.
  final Object? result;

  /// Called before the dialog closes.
  final VoidCallback? onPressed;
  final RubberButtonVariant variant;
  final Widget? leading;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return RubberButton(
      variant: variant,
      leading: leading,
      autofocus: autofocus,
      onPressed: () {
        onPressed?.call();
        Navigator.of(context).pop(result);
      },
      child: child,
    );
  }
}
