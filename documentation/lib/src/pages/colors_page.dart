import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import '../widgets/api_reference.dart';
import '../widgets/code_block.dart';
import '../widgets/doc_text.dart';
import '../widgets/doc_widgets.dart';

class ColorsPage extends StatelessWidget {
  const ColorsPage({super.key});

  static const List<DocSectionRef> sections = [
    DocSectionRef('presets', 'Presets'),
    DocSectionRef('two-tone', 'Two-tone gradients'),
    DocSectionRef('from-seed', 'From a seed color'),
    DocSectionRef('solid', 'Solid colors'),
    DocSectionRef('anatomy', 'Anatomy of a RubberColor'),
    DocSectionRef('api', 'API reference'),
  ];

  static const List<(String, RubberColor)> presets = [
    ('holo', RubberColor.holo),
    ('lime', RubberColor.lime),
    ('ocean', RubberColor.ocean),
    ('honey', RubberColor.honey),
    ('cherry', RubberColor.cherry),
    ('grape', RubberColor.grape),
    ('bubblegum', RubberColor.bubblegum),
    ('frost', RubberColor.frost),
    ('lilac', RubberColor.lilac),
    ('nebula', RubberColor.nebula),
    ('dusk', RubberColor.dusk),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DocHeader(
          eyebrow: 'Foundations',
          title: 'Colors',
          lead:
              'A RubberColor is a whole material, not one color: a gradient, a rim, a deep shade for shadows '
              'and glow, a readable color for content on top, and the color of its glitter.',
        ),
        const Prose('Every component takes one through its `color` parameter:'),
        const CodeBlock(
          'RubberButton(color: RubberColor.lime, ...)                                          // a preset\n'
          'RubberButton(color: RubberColor.twoTone(Color(0xFFFFB199), Color(0xFF9CC9FF)), ...) // two colors\n'
          'RubberButton(color: RubberColor.fromSeed(Color(0xFF39C6B5)), ...)                   // from a seed\n'
          'RubberButton(color: RubberColor.solid(Color(0xFFFF8FC0)), ...)                      // one flat color\n'
          'RubberButton(color: RubberColor.grape.toSolid(), ...)                               // flattened',
        ),
        const DocHeading(
          id: 'presets',
          title: 'Presets',
          intro: 'Click a swatch to copy it. frost and lilac are light surfaces, nebula and dusk dark ones.',
        ),
        _SwatchGrid(items: [for (final (name, c) in presets) (name, c, 'RubberColor.$name')]),
        const DocHeading(
          id: 'two-tone',
          title: 'Two-tone gradients',
          intro: 'Any two colors become rubber with a rim, depth and readable text.',
        ),
        _SwatchGrid(
          items: [
            (
              'peach / sky',
              RubberColor.twoTone(Color(0xFFFFB199), Color(0xFF9CC9FF)),
              'RubberColor.twoTone(Color(0xFFFFB199), Color(0xFF9CC9FF))',
            ),
            (
              'mint / lemon',
              RubberColor.twoTone(Color(0xFF7CF5C8), Color(0xFFFFF08A)),
              'RubberColor.twoTone(Color(0xFF7CF5C8), Color(0xFFFFF08A))',
            ),
            (
              'coral / violet',
              RubberColor.twoTone(Color(0xFFFF7A8A), Color(0xFF8E7BFF)),
              'RubberColor.twoTone(Color(0xFFFF7A8A), Color(0xFF8E7BFF))',
            ),
            (
              'night / teal',
              RubberColor.twoTone(Color(0xFF2B2E6E), Color(0xFF1FB5A8)),
              'RubberColor.twoTone(Color(0xFF2B2E6E), Color(0xFF1FB5A8))',
            ),
          ],
        ),
        const DocHeading(
          id: 'from-seed',
          title: 'From a seed color',
          intro: 'One color grows a holographic set: neighbouring hues, a rim and a deep shade.',
        ),
        _SwatchGrid(
          items: [
            for (final (name, seed) in const [
              ('teal', Color(0xFF39C6B5)),
              ('tangerine', Color(0xFFFF8A3D)),
              ('royal', Color(0xFF3D5AFE)),
              ('rose', Color(0xFFE84393)),
              ('olive', Color(0xFF8AA33A)),
            ])
              (
                name,
                RubberColor.fromSeed(seed),
                'RubberColor.fromSeed(Color(0x${seed.toARGB32().toRadixString(16).toUpperCase()}))',
              ),
          ],
        ),
        const DocHeading(
          id: 'solid',
          title: 'Solid colors',
          intro:
              'No gradient, still rubber: the rim, gloss and physics stay. Set gradient: false on the theme '
              'to flatten everything at once.',
        ),
        _SwatchGrid(
          items: [
            ('solid pink', RubberColor.solid(Color(0xFFFF8FC0)), 'RubberColor.solid(Color(0xFFFF8FC0))'),
            ('ocean, flat', RubberColor.ocean.toSolid(), 'RubberColor.ocean.toSolid()'),
            ('honey, flat', RubberColor.honey.toSolid(), 'RubberColor.honey.toSolid()'),
            ('grape, flat', RubberColor.grape.toSolid(), 'RubberColor.grape.toSolid()'),
          ],
        ),
        const DocHeading(id: 'anatomy', title: 'Anatomy of a RubberColor'),
        const Prose(
          '- `colors`: the gradient stops (one color for a solid).\n'
          '- `rim`: the glassy lip around the edge.\n'
          '- `deep`: the shadow in light mode and the glow in dark mode.\n'
          '- `on`: text and icons on top of the rubber.\n'
          '- `glitter`: the sparkle color of the glitter texture.\n'
          '- `opacity`: how see-through the rubber is.',
        ),
        const CodeBlock(
          'const brand = RubberColor(\n'
          '  colors: [Color(0xFF8C7CFF), Color(0xFF6FB6FF), Color(0xFFF4BDF3)],\n'
          '  rim: Color(0xFFE9E4FF),\n'
          '  deep: Color(0xFF5B49D6),\n'
          '  on: Color(0xFFFFFFFF),\n'
          ');',
        ),
        const ApiReference(files: ['rubber_color.dart']),
      ],
    );
  }
}

class _SwatchGrid extends StatelessWidget {
  const _SwatchGrid({required this.items});

  final List<(String, RubberColor, String)> items;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        for (final (name, color, code) in items)
          SizedBox(
            width: 150,
            height: 92,
            child: RubberTooltip(
              message: 'Copy $code',
              child: RubberPressable(
                color: color,
                padding: const EdgeInsets.all(12),
                semanticLabel: 'Copy $name',
                onPressed: () => copyToClipboard(context, code, message: 'Copied $code'),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    name,
                    style: theme.typography.small.copyWith(color: color.on, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
