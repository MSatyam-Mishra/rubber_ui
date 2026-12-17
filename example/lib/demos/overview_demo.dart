import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo overviewDemo = Demo(
  name: 'Overview',
  group: 'Getting started',
  description: 'Squishy, wobbly rubber components for Flutter. Every surface is a soft body: hover it, press it, '
      'drag an edge outward and let go. The switches above re-skin every page.',
  builder: _build,
);

Widget _build(BuildContext context) {
  return const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(
        title: 'Textures & finishes',
        description: 'The pattern inside the rubber can be anything: pick a built-in, configure one, layer several, '
            'or paint your own. Each finish changes how shiny the rubber is.',
        child: _TexturesDemo(),
      ),
      DemoSection(
        title: 'Materials',
        description: 'Every surface takes a SlimeColor: holographic presets, two-tone gradients, or one seed color.',
        child: _MaterialsDemo(),
      ),
    ],
  );
}

class _TexturesDemo extends StatelessWidget {
  const _TexturesDemo();

  @override
  Widget build(BuildContext context) {
    final type = SlimeTheme.of(context).typography;
    const colors = SlimeColor.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final finish in SlimeFinish.values) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12, top: 6),
            child: Text(finishName(finish), style: type.large),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < textureChoices.length; i++)
                SizedBox(
                  width: 140,
                  height: 82,
                  child: SlimeBody(
                    color: colors[i % colors.length],
                    texture: textureChoices[i].$2,
                    finish: finish,
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        textureChoices[i].$1,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}

class _MaterialsDemo extends StatelessWidget {
  const _MaterialsDemo();

  @override
  Widget build(BuildContext context) {
    final swatches = <(String, SlimeColor)>[
      ('Holo', SlimeColor.holo),
      ('Lime', SlimeColor.lime),
      ('Ocean', SlimeColor.ocean),
      ('Honey', SlimeColor.honey),
      ('Cherry', SlimeColor.cherry),
      ('Grape', SlimeColor.grape),
      ('Bubblegum', SlimeColor.bubblegum),
      ('Two-tone: peach / sky', SlimeColor.twoTone(const Color(0xFFFFB199), const Color(0xFF9CC9FF))),
      ('Two-tone: mint / violet', SlimeColor.twoTone(const Color(0xFF9CF2D3), const Color(0xFFB59CFF))),
      ('From seed: teal', SlimeColor.fromSeed(const Color(0xFF39C6B5))),
    ];
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        for (final (name, color) in swatches)
          SizedBox(
            width: 142,
            height: 92,
            child: SlimeBody(
              color: color,
              padding: const EdgeInsets.all(14),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.2)),
              ),
            ),
          ),
      ],
    );
  }
}
