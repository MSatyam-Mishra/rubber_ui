import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';
import 'package:rubber_ui_example/gallery.dart' show ShowcaseControls;

import 'settings.dart';
import 'shell/docs_shell.dart';

/// The route the site was opened at: the URL fragment on the web
/// (`#/components/button?dark`), else the platform's default route.
Uri startUri() {
  final fragment = Uri.base.fragment;
  if (fragment.isNotEmpty) return Uri.tryParse(fragment) ?? Uri(path: '/');
  final route = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  return Uri.tryParse(route) ?? Uri(path: '/');
}

/// Settings from the URL query (`?dark&scheme=ocean&texture=bubbles`).
DocsSettings settingsFromUri(Uri uri, DocsSettings base) {
  final q = uri.queryParameters;
  final scheme = RubberScheme.values.where((s) => s.name == q['scheme']).firstOrNull;
  final texture = textureChoices.indexWhere((t) => t.name.toLowerCase() == q['texture']?.toLowerCase());
  return base.copyWith(
    dark: q.containsKey('dark') ? true : (q.containsKey('light') ? false : null),
    scheme: scheme,
    texture: texture >= 0 ? texture : null,
    gradient: q.containsKey('solid') ? false : null,
  );
}

class DocsApp extends StatefulWidget {
  const DocsApp({super.key, this.initialSlug, this.initialSettings});

  /// Page to open first, e.g. `components/button` (defaults to the URL).
  final String? initialSlug;

  /// Defaults to the URL options, then the platform's light / dark mode.
  final DocsSettings? initialSettings;

  @override
  State<DocsApp> createState() => _DocsAppState();
}

class _DocsAppState extends State<DocsApp> with WidgetsBindingObserver {
  late DocsSettings _settings;
  final GlobalKey<DocsShellState> _shell = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Registered before WidgetsApp's own observer, so URL changes (typing a
    // new #/path, browser back and forward) open a page in the shell instead
    // of pushing an unknown named route.
    WidgetsBinding.instance.addObserver(this);
    final platformDark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    _settings = widget.initialSettings ?? settingsFromUri(startUri(), DocsSettings(dark: platformDark));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async {
    final shell = _shell.currentState;
    if (shell == null) return false;
    shell.openFromUrl(routeInformation.uri.path);
    return true;
  }

  void _update(DocsSettings next) {
    if (next != _settings) setState(() => _settings = next);
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    return DocsSettingsScope(
      settings: s,
      onChanged: _update,
      // The theming demo of the example gallery switches the site's scheme.
      child: ShowcaseControls(
        scheme: s.scheme,
        gradient: s.gradient,
        onScheme: (v) => _update(s.copyWith(scheme: v)),
        onGradient: (v) => _update(s.copyWith(gradient: v)),
        child: RubberApp(
          title: 'Rubber UI',
          debugShowCheckedModeBanner: false,
          theme: s.theme,
          initialRoute: '/',
          home: DocsShell(key: _shell, initialSlug: widget.initialSlug ?? startUri().path),
        ),
      ),
    );
  }
}
