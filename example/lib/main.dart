import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import 'demos/registry.dart';
import 'gallery.dart';

void main() => runApp(const ShowcaseApp());

/// The route the app was opened at: the platform's default route, or on the
/// web the URL fragment (#/switch?light), which some setups don't forward.
String startRoute() {
  final route = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  if (route != '/' && route.isNotEmpty) return route;
  final fragment = Uri.base.fragment;
  return fragment.isEmpty ? route : fragment;
}

/// Everything the settings bar controls.
@immutable
class ShowcaseSettings {
  const ShowcaseSettings({
    this.dark = true,
    this.wobble = RubberWobble.rubber,
    this.texture = RubberTexture.glitter,
    this.finish = RubberFinish.glossy,
    this.scheme = RubberScheme.royal,
    this.gradient = true,
  });

  final bool dark;
  final RubberWobble wobble;
  final RubberTexture texture;
  final RubberFinish finish;
  final RubberScheme scheme;
  final bool gradient;

  ShowcaseSettings copyWith({
    bool? dark,
    RubberWobble? wobble,
    RubberTexture? texture,
    RubberFinish? finish,
    RubberScheme? scheme,
    bool? gradient,
  }) {
    return ShowcaseSettings(
      dark: dark ?? this.dark,
      wobble: wobble ?? this.wobble,
      texture: texture ?? this.texture,
      finish: finish ?? this.finish,
      scheme: scheme ?? this.scheme,
      gradient: gradient ?? this.gradient,
    );
  }
}

class ShowcaseApp extends StatefulWidget {
  const ShowcaseApp({super.key, this.initialDemo, this.initialSettings});

  /// Slug of the page to open first (defaults to the URL path, then Overview).
  final String? initialDemo;

  /// Settings to start with (defaults to the URL options, then dark royal).
  final ShowcaseSettings? initialSettings;

  @override
  State<ShowcaseApp> createState() => _ShowcaseAppState();
}

class _ShowcaseAppState extends State<ShowcaseApp> {
  ShowcaseSettings _settings = const ShowcaseSettings();

  @override
  void initState() {
    super.initState();
    if (widget.initialSettings != null) {
      _settings = widget.initialSettings!;
      return;
    }
    // URL options (web), handy for screenshots: #/button?light&scheme=cobalt&solid
    final query =
        Uri.tryParse(startRoute())?.queryParameters ?? const <String, String>{};
    final scheme = RubberScheme.values
        .where((s) => s.name == query['scheme'])
        .firstOrNull;
    _settings = _settings.copyWith(
      dark: query.containsKey('light') ? false : null,
      gradient: query.containsKey('solid') ? false : null,
      scheme: scheme,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    final theme = s.dark
        ? RubberThemeData.dark(
            scheme: s.scheme,
            gradient: s.gradient,
            wobble: s.wobble,
            texture: s.texture,
            finish: s.finish,
          )
        : RubberThemeData.light(
            scheme: s.scheme,
            gradient: s.gradient,
            wobble: s.wobble,
            texture: s.texture,
            finish: s.finish,
          );
    return RubberApp(
      title: 'Rubber UI',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: ShowcaseControls(
        scheme: s.scheme,
        gradient: s.gradient,
        onScheme: (v) =>
            setState(() => _settings = _settings.copyWith(scheme: v)),
        onGradient: (v) =>
            setState(() => _settings = _settings.copyWith(gradient: v)),
        child: GalleryShell(
          settings: s,
          onChanged: (next) => setState(() => _settings = next),
          initialDemo: widget.initialDemo,
        ),
      ),
    );
  }
}

/// Sidebar of components + the selected demo page.
class GalleryShell extends StatefulWidget {
  const GalleryShell({
    super.key,
    required this.settings,
    required this.onChanged,
    this.initialDemo,
  });

  final ShowcaseSettings settings;
  final ValueChanged<ShowcaseSettings> onChanged;
  final String? initialDemo;

  @override
  State<GalleryShell> createState() => _GalleryShellState();
}

class _GalleryShellState extends State<GalleryShell> {
  late int _index;
  final ScrollController _page = ScrollController();

  @override
  void initState() {
    super.initState();
    final slug =
        widget.initialDemo ??
        Uri.tryParse(startRoute())?.pathSegments
            .where((s) => s.isNotEmpty)
            .firstOrNull;
    _index = slug == null ? 0 : allDemos.indexWhere((d) => d.slug == slug);
    if (_index < 0) _index = 0;
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _select(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    if (_page.hasClients) _page.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final demo = allDemos[_index];
    final wide = MediaQuery.sizeOf(context).width >= 860;
    final page = _DemoPage(
      key: ValueKey(demo.slug),
      demo: demo,
      controller: _page,
      settings: widget.settings,
      onChanged: widget.onChanged,
      prev: _index > 0 ? () => _select(_index - 1) : null,
      next: _index < allDemos.length - 1 ? () => _select(_index + 1) : null,
      prevName: _index > 0 ? allDemos[_index - 1].name : null,
      nextName: _index < allDemos.length - 1 ? allDemos[_index + 1].name : null,
    );
    if (!wide) return page;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 236,
          child: _Nav(selected: _index, onSelect: _select),
        ),
        Expanded(child: page),
      ],
    );
  }
}

class _Nav extends StatelessWidget {
  const _Nav({required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    final children = <Widget>[];
    String? group;
    for (var i = 0; i < allDemos.length; i++) {
      final d = allDemos[i];
      if (d.group != group) {
        group = d.group;
        children.add(
          Padding(
            padding: EdgeInsets.fromLTRB(14, children.isEmpty ? 0 : 18, 0, 6),
            child: Text(
              group.toUpperCase(),
              style: type.small.copyWith(
                color: theme.mutedForeground,
                letterSpacing: 1.1,
                fontSize: 11,
              ),
            ),
          ),
        );
      }
      children.add(
        RubberIndicatorTarget(
          id: i,
          child: _NavItem(
            label: d.name,
            selected: i == selected,
            onTap: () => onSelect(i),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 4, 0),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(4, 26, 10, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 0, 22),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 38,
                    child: RubberBody(
                      circle: true,
                      color: theme.primary,
                      child: const Center(
                        child: RubberIcon(RubberIcons.sparkles, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      'Rubber UI',
                      style: type.h4,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            RubberIndicator(
              active: selected,
              circle: true,
              color: theme.primary,
              texture: RubberTexture.none,
              elevation: 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.selected
        ? theme.primary.on
        : (_hover
              ? theme.foreground
              : theme.foreground.withValues(alpha: 0.72));
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 13.5,
              color: color,
              fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoPage extends StatelessWidget {
  const _DemoPage({
    super.key,
    required this.demo,
    required this.controller,
    required this.settings,
    required this.onChanged,
    this.prev,
    this.next,
    this.prevName,
    this.nextName,
  });

  final Demo demo;
  final ScrollController controller;
  final ShowcaseSettings settings;
  final ValueChanged<ShowcaseSettings> onChanged;
  final VoidCallback? prev, next;
  final String? prevName, nextName;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(28, 26, 28, 80),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SettingsBar(settings: settings, onChanged: onChanged),
              const SizedBox(height: 34),
              Text(demo.name, style: type.h1),
              const SizedBox(height: 8),
              Text(demo.description, style: type.lead),
              const SizedBox(height: 34),
              Builder(builder: demo.builder),
              const SizedBox(height: 20),
              const RubberSeparator(),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (prev != null)
                    RubberButton(
                      variant: RubberButtonVariant.ghost,
                      leading: const RubberIcon(RubberIcons.chevronLeft),
                      onPressed: prev,
                      child: Text(prevName!),
                    ),
                  const Spacer(),
                  if (next != null)
                    RubberButton(
                      variant: RubberButtonVariant.ghost,
                      trailing: const RubberIcon(RubberIcons.chevronRight),
                      onPressed: next,
                      child: Text(nextName!),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsBar extends StatelessWidget {
  const _SettingsBar({required this.settings, required this.onChanged});

  final ShowcaseSettings settings;
  final ValueChanged<ShowcaseSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final s = settings;
    Widget pill(
      String label,
      bool selected,
      VoidCallback onPressed, {
      RubberIcons? icon,
      Widget? leading,
    }) => RubberButton(
      size: RubberButtonSize.sm,
      pill: true,
      variant: selected
          ? RubberButtonVariant.primary
          : RubberButtonVariant.ghost,
      leading: leading ?? (icon == null ? null : RubberIcon(icon)),
      onPressed: onPressed,
      child: Text(label),
    );
    Widget row(String name, List<Widget> pills) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                name,
                style: theme.typography.small.copyWith(
                  color: theme.mutedForeground,
                ),
              ),
            ),
          ),
          Expanded(child: Wrap(spacing: 6, runSpacing: 6, children: pills)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row('Theme', [
          pill(
            'Dark',
            s.dark,
            () => onChanged(s.copyWith(dark: true)),
            icon: RubberIcons.moon,
          ),
          pill(
            'Light',
            !s.dark,
            () => onChanged(s.copyWith(dark: false)),
            icon: RubberIcons.sun,
          ),
          const SizedBox(width: 18),
          for (final (name, preset) in const [
            ('Firm', RubberWobble.firm),
            ('Rubber', RubberWobble.rubber),
            ('Jelly', RubberWobble.jelly),
          ])
            pill(
              name,
              s.wobble == preset,
              () => onChanged(s.copyWith(wobble: preset)),
            ),
          const SizedBox(width: 18),
          for (final f in RubberFinish.values)
            pill(
              finishName(f),
              s.finish == f,
              () => onChanged(s.copyWith(finish: f)),
            ),
        ]),
        row('Color', [
          for (final scheme in RubberScheme.values)
            pill(
              scheme.label,
              s.scheme == scheme,
              () => onChanged(s.copyWith(scheme: scheme)),
              leading: ColorSwatchDot(
                color: RubberThemeData.light(
                  scheme: scheme,
                  gradient: s.gradient,
                ).primary,
              ),
            ),
        ]),
        row('Fill', [
          pill(
            'Gradient',
            s.gradient,
            () => onChanged(s.copyWith(gradient: true)),
          ),
          pill(
            'Solid',
            !s.gradient,
            () => onChanged(s.copyWith(gradient: false)),
          ),
        ]),
        row('Texture', [
          for (final (name, t) in textureChoices)
            pill(name, s.texture == t, () => onChanged(s.copyWith(texture: t))),
        ]),
      ],
    );
  }
}
