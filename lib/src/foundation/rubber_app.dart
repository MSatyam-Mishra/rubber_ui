import 'package:flutter/widgets.dart';

import 'rubber_theme.dart';

/// A [WidgetsApp] configured for Rubber UI (no Material, no Cupertino).
///
/// Provides the [RubberTheme], default text and icon styles, the page
/// background, a [Navigator] and an [Overlay] (needed for dialogs).
class RubberApp extends StatelessWidget {
  const RubberApp({
    super.key,
    this.home,
    this.theme,
    this.title = '',
    this.routes = const <String, WidgetBuilder>{},
    this.initialRoute,
    this.navigatorKey,
    this.builder,
    this.debugShowCheckedModeBanner = true,
  });

  final Widget? home;
  final RubberThemeData? theme;
  final String title;
  final Map<String, WidgetBuilder> routes;
  final String? initialRoute;
  final GlobalKey<NavigatorState>? navigatorKey;
  final TransitionBuilder? builder;
  final bool debugShowCheckedModeBanner;

  @override
  Widget build(BuildContext context) {
    final data = theme ?? RubberThemeData.light();
    return RubberTheme(
      data: data,
      child: WidgetsApp(
        title: title,
        color: data.primary.base,
        home: home,
        routes: routes,
        initialRoute: initialRoute,
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: debugShowCheckedModeBanner,
        textStyle: data.textStyle,
        pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
            PageRouteBuilder<T>(
              settings: settings,
              pageBuilder: (context, animation, secondaryAnimation) =>
                  builder(context),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) => FadeTransition(opacity: animation, child: child),
            ),
        builder: (context, child) {
          Widget result = IconTheme(
            data: IconThemeData(color: data.foreground, size: 20),
            child: ColoredBox(
              color: data.background,
              child: child ?? const SizedBox.shrink(),
            ),
          );
          if (builder != null) result = builder!(context, result);
          return result;
        },
      ),
    );
  }
}
