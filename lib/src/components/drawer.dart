import 'package:flutter/widgets.dart';

import '../foundation/rubber_color.dart';
import '../foundation/rubber_layer.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_theme.dart';
import 'sheet.dart';

/// Shows a [RubberDrawer] (or any widget) in a rubber drawer that rises from
/// the bottom of the screen.
///
/// Grab it anywhere and pull it down to dismiss it; a quick flick is enough.
/// Pull it up and the rubber stretches with growing resistance, then springs
/// back with a wobble. With [snapPoints] (fractions of the screen height,
/// e.g. `[0.4, 0.9]`) it rests at the nearest one when released, starting at
/// [initialSnap].
Future<T?> showRubberDrawer<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  List<double>? snapPoints,
  int initialSnap = 0,
  RubberColor? color,
  bool barrierDismissible = true,
  bool enableDrag = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  return navigator.push<T>(
    RubberDrawerRoute<T>(
      builder: builder,
      color: color,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      scrimColor: RubberTheme.of(context).barrierColor,
      barrierDismissible: barrierDismissible,
      enableDrag: enableDrag,
      snapPoints: snapPoints,
      initialSnap: initialSnap,
      settings: routeSettings,
    ),
  );
}

/// The popup route used by [showRubberDrawer]: a [RubberSheetRoute] attached
/// to the bottom edge.
class RubberDrawerRoute<T> extends RubberSheetRoute<T> {
  RubberDrawerRoute({
    required super.builder,
    super.color,
    super.themes,
    super.scrimColor,
    super.barrierDismissible,
    super.barrierLabel,
    super.enableDrag,
    super.snapPoints,
    super.initialSnap,
    super.semanticLabel = 'Drawer',
    super.settings,
  }) : super(side: RubberSide.bottom);
}

/// The content of a drawer: a grab handle, a centered header ([title],
/// [description]), a scrollable body ([child]) and full-width footer
/// [actions] stacked vertically. Show it with [showRubberDrawer].
///
/// The content column is centered and at most [maxContentWidth] wide, while
/// the rubber spans the whole screen width.
class RubberDrawer extends StatelessWidget {
  const RubberDrawer({
    super.key,
    this.title,
    this.description,
    this.child,
    this.actions = const <Widget>[],
    this.showHandle = true,
    this.maxContentWidth = 480,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 20),
    this.centerHeader = true,
  });

  final Widget? title;
  final Widget? description;

  /// The body. It scrolls when it does not fit.
  final Widget? child;

  /// Footer buttons, stretched to full width and stacked.
  final List<Widget> actions;

  /// Show the grab handle at the top.
  final bool showHandle;
  final double maxContentWidth;
  final EdgeInsets padding;

  /// Center the title and description (otherwise start-aligned).
  final bool centerHeader;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final on = DefaultTextStyle.of(context).style.color ?? theme.foreground;
    final hasHeader = title != null || description != null;
    final align = centerHeader
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = centerHeader ? TextAlign.center : TextAlign.start;

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHandle)
          const RubberSheetHandle(padding: EdgeInsets.only(top: 12, bottom: 6)),
        if (hasHeader)
          Padding(
            padding: EdgeInsets.fromLTRB(
              padding.left,
              padding.top + 6,
              padding.right,
              0,
            ),
            child: Column(
              crossAxisAlignment: align,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null)
                  DefaultTextStyle.merge(
                    textAlign: textAlign,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                    child: title!,
                  ),
                if (description != null) ...[
                  if (title != null) const SizedBox(height: 4),
                  DefaultTextStyle.merge(
                    textAlign: textAlign,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: on.withValues(alpha: 0.72),
                    ),
                    child: description!,
                  ),
                ],
              ],
            ),
          )
        else
          SizedBox(height: padding.top),
        if (child != null)
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                padding.left,
                hasHeader ? 16 : 0,
                padding.right,
                4,
              ),
              child: RubberContentLayer(child: child),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            padding.left,
            actions.isEmpty ? 0 : 16,
            padding.right,
            padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                actions[i],
              ],
            ],
          ),
        ),
      ],
    );

    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: column,
      ),
    );
  }
}
