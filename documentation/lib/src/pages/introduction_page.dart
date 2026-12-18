import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import '../shell/docs_nav.dart';
import '../widgets/code_block.dart';
import '../widgets/doc_text.dart';
import '../widgets/doc_widgets.dart';

const String quickStartCode = '''import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

void main() => runApp(
      RubberApp(
        theme: RubberThemeData.dark(),
        home: Builder(
          builder: (context) => Center(
            child: RubberButton(
              onPressed: () => showRubberAlertDialog<bool>(
                context: context,
                builder: (_) => const RubberAlertDialog(
                  title: Text('Are you absolutely sure?'),
                  description: Text('This action cannot be undone.'),
                  actions: [
                    RubberAlertDialogCancel(child: Text('Cancel')),
                    RubberAlertDialogAction(child: Text('Continue')),
                  ],
                ),
              ),
              child: const Text('Show Dialog'),
            ),
          ),
        ),
      ),
    );''';

class IntroductionPage extends StatelessWidget {
  const IntroductionPage({super.key});

  static const List<DocSectionRef> sections = [
    DocSectionRef('playground', 'Try it'),
    DocSectionRef('what-is', 'What is Rubber UI?'),
    DocSectionRef('highlights', 'Highlights'),
    DocSectionRef('at-a-glance', 'At a glance'),
    DocSectionRef('quick-start', 'Quick start'),
    DocSectionRef('next-steps', 'Next steps'),
  ];

  @override
  Widget build(BuildContext context) {
    final nav = DocsNav.of(context);
    final components = docPages.where((p) => p.isComponent).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DocHeader(
          eyebrow: 'Introduction',
          title: 'Rubber UI',
          holo: true,
          lead:
              'Squishy, wobbly, holographic rubber components for Flutter. Every surface is a soft body '
              'with real spring physics: hover it, press it, drag an edge outward and let go.',
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            RubberButton(
              trailing: const RubberIcon(RubberIcons.arrowRight),
              onPressed: () => nav.go('installation'),
              child: const Text('Get started'),
            ),
            RubberButton(
              variant: RubberButtonVariant.outline,
              leading: const RubberIcon(RubberIcons.layers),
              onPressed: () => nav.go('components'),
              child: Text('Browse $components components'),
            ),
            RubberButton(
              variant: RubberButtonVariant.ghost,
              leading: const RubberIcon(RubberIcons.settings),
              onPressed: () => nav.go('theming'),
              child: const Text('Theming'),
            ),
          ],
        ),
        const Gap(28),
        const DocHeading(
          id: 'playground',
          title: 'Try it',
          intro:
              'Everything below is live. Poke it, drag it, toggle it, and use the controls in the top right '
              'corner to re-skin the whole site.',
        ),
        const _Playground(),
        const DocHeading(id: 'what-is', title: 'What is Rubber UI?'),
        const Prose(
          'Rubber UI is a component library for Flutter that is built on `package:flutter/widgets.dart` only. '
          'There is no Material and no Cupertino underneath: every button, field, menu and dialog is drawn by '
          'the library itself, as a piece of holographic rubber.',
        ),
        const Prose(
          'Each surface is a `RubberBody`: a ring of springs around its outline plus a squash and stretch spring. '
          'Surfaces wobble gently when idle, lean toward the cursor on hover, squash when pressed and stretch '
          'after the pointer when you drag past an edge. Panels pop out of their trigger with an elastic '
          'overshoot, and a gooey `RubberIndicator` blob slides between tabs, menu items and sidebar entries.',
        ),
        const Callout(
          title: 'This site is the demo',
          body:
              'The documentation is a Flutter web app made only of rubber_ui components: the sidebar, the '
              'breadcrumb, the search palette, the code blocks, the tables and the theme controls.',
        ),
        const DocHeading(id: 'highlights', title: 'Highlights'),
        const _Highlights(),
        const DocHeading(id: 'at-a-glance', title: 'At a glance'),
        _Stats(components: components),
        const DocHeading(
          id: 'quick-start',
          title: 'Quick start',
          intro: 'A whole app: a rubber button that opens a rubber alert dialog.',
        ),
        const CodeBlock(quickStartCode, title: 'lib/main.dart'),
        const DocHeading(id: 'next-steps', title: 'Next steps'),
        for (final (slug, icon, title, text) in const [
          ('installation', RubberIcons.download, 'Installation', 'Add the package and wrap your app.'),
          ('theming', RubberIcons.settings, 'Theming', 'Schemes, seeds, gradients and the theme tokens.'),
          ('components', RubberIcons.layers, 'Components', 'Every component with live examples and API.'),
          ('icons', RubberIcons.image, 'Icons', 'The built-in icon set, searchable.'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: RubberItem(
              variant: RubberItemVariant.outline,
              icon: RubberIcon(icon),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              description: Text(text),
              trailing: const RubberIcon(RubberIcons.chevronRight),
              onPressed: () => nav.go(slug),
            ),
          ),
      ],
    );
  }
}

class _Playground extends StatefulWidget {
  const _Playground();

  @override
  State<_Playground> createState() => _PlaygroundState();
}

class _PlaygroundState extends State<_Playground> {
  bool _on = true;
  bool? _checked = true;
  double _volume = 0.6;
  int _likes = 3;
  String _size = 'M';

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberCard(
      squishy: false,
      title: const Text('A handful of rubber'),
      description: const Text('Hover, press and drag past the edges.'),
      action: RubberBadge(value: _likes, child: Text('$_likes likes')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RubberButton(
                leading: const RubberIcon(RubberIcons.heart),
                onPressed: () => setState(() => _likes++),
                child: const Text('Like'),
              ),
              RubberButton(
                variant: RubberButtonVariant.secondary,
                onPressed: () => setState(() => _likes = 0),
                child: const Text('Reset'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => RubberSonner.success(context, 'Boing!', description: 'That was a rubber toast.'),
                child: const Text('Toast'),
              ),
              RubberToggleGroup<String>(
                value: {_size},
                onChanged: (v) {
                  if (v.isNotEmpty) setState(() => _size = v.first);
                },
                items: const [
                  RubberToggleGroupItem(value: 'S', label: Text('S')),
                  RubberToggleGroupItem(value: 'M', label: Text('M')),
                  RubberToggleGroupItem(value: 'L', label: Text('L')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 28,
            runSpacing: 16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RubberSwitch(value: _on, onChanged: (v) => setState(() => _on = v), label: const Text('Bouncy')),
              RubberCheckbox(
                value: _checked,
                onChanged: (v) => setState(() => _checked = v),
                label: const Text('Extra glitter'),
              ),
              SizedBox(
                width: 220,
                child: Row(
                  children: [
                    RubberIcon(RubberIcons.minus, size: 14, color: theme.mutedForeground),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RubberSlider(
                        value: _volume,
                        onChanged: (v) => setState(() => _volume = v),
                        semanticLabel: 'Stretch',
                      ),
                    ),
                    const SizedBox(width: 8),
                    RubberIcon(RubberIcons.plus, size: 14, color: theme.mutedForeground),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          RubberProgress(value: _volume),
        ],
      ),
    );
  }
}

class _Highlights extends StatelessWidget {
  const _Highlights();

  static const _items = [
    (
      RubberIcons.sparkles,
      'Holographic rubber',
      'Iridescent or two-tone gradients, a texture inside (glitter, bubbles, marble...) and a glossy, '
          'satin or matte finish. Colored shadows in light mode, a neon glow in dark mode.',
    ),
    (
      RubberIcons.refresh,
      'Real spring physics',
      'Soft bodies that wobble, squash, stretch past their edges and snap back. Three wobble presets, or '
          'tune the springs yourself.',
    ),
    (
      RubberIcons.layers,
      'No Material, no Cupertino',
      'Built on the widgets layer only, with its own icons, overlays, menus, dialogs and text fields. Bring '
          'your own WidgetsApp or use RubberApp.',
    ),
    (
      RubberIcons.settings,
      'Themeable to the core',
      'Eight color schemes in light and dark, a theme from any seed color, solid or gradient fills, and a '
          'RubberColor on every component.',
    ),
    (
      RubberIcons.keyboard,
      'Keyboard and screen readers',
      'Focus rings, Tab order, Enter and Space, arrow keys and typeahead in menus, Escape to close, and '
          'semantics on every control.',
    ),
    (
      RubberIcons.command,
      'Composable',
      'Small pieces that fit together: sidebars of items, menus of menu items, fields of labels and inputs, '
          'dialogs of actions.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 16.0;
        final cols = constraints.maxWidth >= 760 ? 3 : (constraints.maxWidth >= 480 ? 2 : 1);
        final width = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (icon, title, body) in _items)
              SizedBox(
                width: width,
                child: RubberItem(
                  variant: RubberItemVariant.muted,
                  leading: SizedBox.square(
                    dimension: 40,
                    child: RubberBody(
                      circle: true,
                      color: theme.primary,
                      interactive: false,
                      child: Center(child: RubberIcon(icon, size: 18, color: theme.primary.on)),
                    ),
                  ),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  description: Text(body),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.components});

  final int components;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final stats = [
      ('$components', 'components'),
      ('${RubberIcons.values.length}', 'icons'),
      ('${RubberScheme.values.length}', 'color schemes'),
      ('${RubberTexture.builtIns.length}', 'textures'),
      ('${RubberFinish.values.length}', 'finishes'),
      ('0', 'Material widgets'),
    ];
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        for (final (value, label) in stats)
          SizedBox(
            width: 132,
            child: RubberBody(
              color: theme.surface,
              texture: RubberTexture.none,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RubberHeading(value, level: 2, holo: true, divider: false),
                  const SizedBox(height: 2),
                  Text(label, style: theme.typography.muted.copyWith(fontSize: 13)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
