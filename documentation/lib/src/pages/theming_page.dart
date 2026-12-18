import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';
import 'package:rubber_ui_example/demos/theming_demo.dart';

import '../registry.dart';
import '../settings.dart';
import '../shell/theme_controls.dart';
import '../widgets/api_reference.dart';
import '../widgets/code_block.dart';
import '../widgets/demo_examples.dart';
import '../widgets/doc_text.dart';
import '../widgets/doc_widgets.dart';

class ThemingPage extends StatelessWidget {
  const ThemingPage({super.key});

  static List<DocSectionRef> get sections => [
    const DocSectionRef('theme-data', 'Theme data'),
    const DocSectionRef('customizer', 'Live customizer'),
    const DocSectionRef('tokens', 'Theme tokens'),
    ...demoSectionRefs('theming'),
    const DocSectionRef('api', 'API reference'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DocHeader(
          eyebrow: 'Foundations',
          title: 'Theming',
          lead:
              'One RubberThemeData colors the whole kit: the page, every surface, quiet controls, text and the '
              'focus ring. Pick a scheme, grow a theme from your brand color, or override any single token.',
        ),
        const DocHeading(id: 'theme-data', title: 'Theme data'),
        const Prose(
          'Pass a `RubberThemeData` to `RubberApp` (or a `RubberTheme`). The `light` and `dark` factories take a '
          '`RubberScheme` and the look of the rubber: `gradient`, `texture`, `finish`, `wobble`, `radius` and '
          '`alive` (idle wobble). A scheme is a gradient: it becomes the primary rubber as it is, and tints the page, '
          'surfaces, text and focus ring. Keep any gradient of your own with `RubberColor.gradient([...])`.',
        ),
        const CodeBlock(
          'RubberApp(\n'
          '  theme: RubberThemeData.light(\n'
          '    scheme: RubberScheme.cobalt,         // 30 gradients: ember, sorbet, dusk, deepSea, fern, onyx...\n'
          '    primary: RubberColor.bubblegum,      // swap just the accent rubber\n'
          '    gradient: true,                      // false: every rubber is one flat color\n'
          '    texture: RubberTexture.bubbles,\n'
          '    finish: RubberFinish.satin,\n'
          '    wobble: RubberWobble.jelly,\n'
          '    radius: 18,\n'
          '  ),\n'
          '  home: const HomePage(),\n'
          ')',
        ),
        const Gap(14),
        const Prose(
          'Need your brand color? `RubberThemeData.fromSeed` grows the page, surfaces, text and focus ring from '
          'one seed, and the primary rubber is a gradient from the seed to an accent.',
        ),
        const CodeBlock(
          'RubberThemeData.fromSeed(\n'
          '  const Color(0xFF39C6B5),\n'
          '  accent: const Color(0xFF8C7CFF),\n'
          '  brightness: Brightness.dark,\n'
          ')',
        ),
        const Gap(14),
        const Prose('Read the theme anywhere below the app with `RubberTheme.of(context)`.'),
        const DocHeading(
          id: 'customizer',
          title: 'Live customizer',
          intro:
              'The same controls as the settings button in the top bar. Change anything: the whole site and '
              'the code below follow.',
        ),
        const _LiveCustomizer(),
        const DocHeading(
          id: 'tokens',
          title: 'Theme tokens',
          intro: 'The values of the current theme. Every component reads its colors from these.',
        ),
        const _Tokens(),
        const DocHeading(id: 'examples', title: 'Examples'),
        Builder(builder: (context) => DemoExamples(demo: themingDemo)),
        const ApiReference(files: ['rubber_theme.dart', 'rubber_app.dart']),
      ],
    );
  }
}

class _LiveCustomizer extends StatelessWidget {
  const _LiveCustomizer();

  @override
  Widget build(BuildContext context) {
    final s = DocsSettingsScope.of(context).settings;
    final code = 'RubberApp(\n  theme: ${s.themeCode.replaceAll('\n', '\n  ')},\n  home: const HomePage(),\n)';
    return LayoutBuilder(
      builder: (context, constraints) {
        final customizer = RubberCard(
          squishy: false,
          padding: const EdgeInsets.all(20),
          child: const ThemeCustomizer(),
        );
        final codeBlock = CodeBlock(code, title: 'Your theme', collapsedLines: null);
        if (constraints.maxWidth < 720) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [customizer, const SizedBox(height: 16), codeBlock],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 340, child: customizer),
            const SizedBox(width: 20),
            Expanded(child: codeBlock),
          ],
        );
      },
    );
  }
}

class _Tokens extends StatelessWidget {
  const _Tokens();

  @override
  Widget build(BuildContext context) {
    final t = RubberTheme.of(context);
    Widget flat(Color c) => Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: c,
        shape: BoxShape.circle,
        border: Border.all(color: t.foreground.withValues(alpha: 0.2)),
      ),
    );
    Widget rubber(RubberColor c) => SizedBox(
      width: 44,
      height: 24,
      child: RubberBody(color: c, borderRadius: 9, interactive: false, elevation: 0.5),
    );
    String hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
    final rows = <(String, Widget, String)>[
      ('background', flat(t.background), hex(t.background)),
      ('foreground', flat(t.foreground), hex(t.foreground)),
      ('mutedForeground', flat(t.mutedForeground), hex(t.mutedForeground)),
      ('primary', rubber(t.primary), 'RubberColor · base ${hex(t.primary.base)}'),
      ('secondary', rubber(t.secondary), 'RubberColor · base ${hex(t.secondary.base)}'),
      ('surface', rubber(t.surface), 'RubberColor · base ${hex(t.surface.base)}'),
      ('info', rubber(t.info), 'RubberColor'),
      ('success', rubber(t.success), 'RubberColor'),
      ('warning', rubber(t.warning), 'RubberColor'),
      ('destructive', rubber(t.destructive), 'RubberColor'),
      ('focusRing', flat(t.focusRing), hex(t.focusRing)),
      ('radius', Text('${t.radius.round()}'), 'double'),
    ];
    return RubberTable(
      dense: true,
      minWidth: 520,
      columns: const [
        RubberTableColumn(header: Text('Token'), flex: 3),
        RubberTableColumn(header: Text('Swatch'), flex: 2),
        RubberTableColumn(header: Text('Value'), flex: 4),
      ],
      rows: [
        for (final (name, swatch, value) in rows)
          RubberTableRow(
            cells: [
              Text(name, style: monoStyle(t, size: 12.5, weight: FontWeight.w600)),
              Align(alignment: Alignment.centerLeft, child: swatch),
              Text(value, style: monoStyle(t, size: 12.5, color: t.mutedForeground)),
            ],
          ),
      ],
    );
  }
}
