import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// Shows a modal [RubberAlertDialog] (or any widget) above the current page.
///
/// The dialog drops in, lands with a rubbery squash and bounce, and pops away
/// when closed. Unlike a regular dialog it does not close on barrier tap by
/// default: the user must pick an action (or press Escape).
Future<T?> showRubberAlertDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = false,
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

/// The popup route used by [showRubberAlertDialog].
class RubberDialogRoute<T> extends PopupRoute<T> {
  RubberDialogRoute({
    required this.builder,
    CapturedThemes? themes,
    Color? barrierColor,
    bool barrierDismissible = false,
    String? barrierLabel,
    super.settings,
  }) : _themes = themes, // ignore: prefer_initializing_formals
       _barrierColor = barrierColor ?? const Color(0x80000000),
       // ignore: prefer_initializing_formals
       _barrierDismissible = barrierDismissible,
       _barrierLabel = barrierLabel ?? 'Dismiss';

  final WidgetBuilder builder;
  final CapturedThemes? _themes;
  final Color _barrierColor;
  final bool _barrierDismissible;
  final String _barrierLabel;

  @override
  Color? get barrierColor => _barrierColor;

  @override
  bool get barrierDismissible => _barrierDismissible;

  @override
  String? get barrierLabel => _barrierLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 700);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = Builder(builder: builder);
    return _themes?.wrap(page) ?? page;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _RubberDialogTransition(animation: animation, child: child);
  }
}

class _RubberDialogTransition extends StatelessWidget {
  const _RubberDialogTransition({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  /// Lands at [_land] of the entrance, then squashes and bounces.
  static const double _land = 0.3;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        final reversing = animation.status == AnimationStatus.reverse;
        double dy = 0, sx = 1, sy = 1, opacity = 1;
        var origin = Alignment.bottomCenter;

        if (reversing) {
          // Pop: a little inflate, then shrink away.
          final q = 1 - t;
          origin = Alignment.center;
          if (q < 0.3) {
            sx = sy = 1 + 0.05 * (q / 0.3);
          } else {
            final k = Curves.easeIn.transform((q - 0.3) / 0.7);
            sx = sy = 1.05 - 0.45 * k;
            opacity = 1 - k;
          }
        } else if (t < _land) {
          // Falling: accelerate down, stretched tall.
          final f = t / _land;
          dy = -70 * (1 - f * f);
          sy = 1.12 - 0.04 * f;
          sx = 0.93 + 0.02 * f;
          opacity = (f * 2.5).clamp(0.0, 1.0);
        } else {
          // Landed: squash, rebound and settle like a rubber ball.
          final q = (t - _land) / (1 - _land);
          final decay = math.exp(-4.2 * q) * (1 - q);
          final squash = 0.16 * decay * math.cos(q * math.pi * 3.4);
          sy = 1 - squash;
          sx = 1 + squash * 0.75;
          dy =
              -22 *
              math.exp(-5 * q) *
              math.sin(q * math.pi * 2.2).abs() *
              (1 - q);
        }

        final blur = (reversing ? t : (t / _land).clamp(0.0, 1.0)) * 5;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (blur > 0.05)
              IgnorePointer(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: const SizedBox.expand(),
                ),
              ),
            RubberFade(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, dy),
                child: Transform(
                  alignment: origin,
                  transform: Matrix4.diagonal3Values(sx, sy, 1),
                  child: child,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A modal dialog that interrupts the user with important content and
/// expects a response. Show it with [showRubberAlertDialog].
class RubberAlertDialog extends StatelessWidget {
  const RubberAlertDialog({
    super.key,
    required this.title,
    this.icon,
    this.description,
    this.content,
    this.actions = const <Widget>[],
    this.color,
    this.maxWidth = 460,
  });

  final Widget title;
  final Widget? icon;
  final Widget? description;

  /// Extra content below the description.
  final Widget? content;

  /// Usually a [RubberAlertDialogCancel] and a [RubberAlertDialogAction].
  final List<Widget> actions;
  final RubberColor? color;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final c = color ?? theme.surface;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: 'Alert dialog',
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
                  entrance: RubberEntrance.splat,
                  entranceDelay: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (icon != null) ...[
                        IconTheme.merge(
                          data: const IconThemeData(size: 26),
                          child: icon!,
                        ),
                        const SizedBox(height: 14),
                      ],
                      DefaultTextStyle.merge(
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                        child: title,
                      ),
                      if (description != null) ...[
                        const SizedBox(height: 8),
                        DefaultTextStyle.merge(
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.55,
                            color: c.on.withValues(alpha: 0.75),
                          ),
                          child: description!,
                        ),
                      ],
                      if (content != null) ...[
                        const SizedBox(height: 16),
                        content!,
                      ],
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 12,
                            runSpacing: 12,
                            children: actions,
                          ),
                        ),
                      ],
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

/// The confirming action of a [RubberAlertDialog]. Closes the dialog with [result].
class RubberAlertDialogAction extends StatelessWidget {
  const RubberAlertDialogAction({
    super.key,
    required this.child,
    this.onPressed,
    this.destructive = false,
    this.result = true,
    this.color,
    this.autofocus = false,
  });

  final Widget child;
  final VoidCallback? onPressed;

  /// Use the theme's destructive rubber.
  final bool destructive;
  final Object? result;
  final RubberColor? color;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberPressable(
      autofocus: autofocus,
      color: color ?? (destructive ? theme.destructive : theme.primary),
      onPressed: () {
        onPressed?.call();
        Navigator.of(context).pop(result);
      },
      child: child,
    );
  }
}

/// The dismissing action of a [RubberAlertDialog]. Closes the dialog with [result].
class RubberAlertDialogCancel extends StatelessWidget {
  const RubberAlertDialogCancel({
    super.key,
    required this.child,
    this.onPressed,
    this.result = false,
    this.color,
    this.autofocus = false,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final Object? result;
  final RubberColor? color;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberPressable(
      autofocus: autofocus,
      color: color ?? theme.secondary,
      texture: RubberTexture.none,
      onPressed: () {
        onPressed?.call();
        Navigator.of(context).pop(result);
      },
      child: child,
    );
  }
}
