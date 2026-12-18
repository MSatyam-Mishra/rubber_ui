import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';
import 'package:rubber_ui_example/demos/overview_demo.dart';
import 'package:rubber_ui_example/gallery.dart' show bubblyGlitter, heartsTexture;

import '../registry.dart';
import '../settings.dart';
import '../widgets/api_reference.dart';
import '../widgets/code_block.dart';
import '../widgets/demo_examples.dart';
import '../widgets/doc_text.dart';
import '../widgets/doc_widgets.dart';

const String _heartsCode = '''/// Rows of little hearts floating upward.
final RubberTexture heartsTexture = RubberTexture.custom((canvas, ctx) {
  final w = ctx.size.width, h = ctx.size.height;
  const gap = 24.0;
  final rise = (ctx.time * 7) % (gap * 2);
  final paint = Paint()
    ..color = const Color(0xFFFFFFFF).withValues(alpha: (ctx.darkRubber ? 0.3 : 0.6) * ctx.strength);
  var row = 0;
  for (var y = -rise; y < h + gap; y += gap, row++) {
    final xo = row.isOdd ? gap / 2 : 0.0;
    for (var x = xo - gap; x < w + gap; x += gap) {
      canvas.drawPath(heartPath(Offset(x + ctx.tilt.dx * 2, y + ctx.tilt.dy * 2), 4.5), paint);
    }
  }
});''';

const String _layeredCode = '''final RubberTexture bubblyGlitter = RubberTexture.layered(const [
  RubberBubblesTexture(),
  RubberGlitterTexture(density: 0.6, stars: false),
]);''';

class TexturesPage extends StatelessWidget {
  const TexturesPage({super.key});

  static List<DocSectionRef> get sections => [
    const DocSectionRef('setting', 'Setting a texture'),
    const DocSectionRef('built-ins', 'Built-in textures'),
    ...demoSectionRefs('overview'),
    const DocSectionRef('configure', 'Configuring a texture'),
    const DocSectionRef('custom', 'Painting your own'),
    const DocSectionRef('layered', 'Layering textures'),
    const DocSectionRef('api', 'API reference'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DocHeader(
          eyebrow: 'Foundations',
          title: 'Textures & finishes',
          lead:
              'The pattern suspended inside the rubber, and how shiny its skin is. Textures move with the '
              'surface: they drift, tilt toward the cursor and sparkle when the rubber wobbles.',
        ),
        const DocHeading(id: 'setting', title: 'Setting a texture'),
        const Prose(
          'Set one texture and one finish for the whole app on the theme, and override them on any component '
          'that takes `texture` or `finish`. `RubberTexture.none` gives plain rubber.',
        ),
        const CodeBlock(
          'RubberThemeData.dark(texture: RubberTexture.marble, finish: RubberFinish.satin)\n'
          '\n'
          'RubberButton(texture: RubberTexture.sprinkles, finish: RubberFinish.matte, ...)\n'
          'RubberBody(texture: RubberTexture.none, child: ...)',
        ),
        const DocHeading(id: 'built-ins', title: 'Built-in textures', intro: 'Click one to use it for the whole site.'),
        const _TexturePicker(),
        const DocHeading(id: 'examples', title: 'Examples'),
        Builder(builder: (context) => DemoExamples(demo: overviewDemo)),
        const DocHeading(
          id: 'configure',
          title: 'Configuring a texture',
          intro: 'The built-ins are classes with knobs: density, colors, spacing, angle and drift.',
        ),
        const CodeBlock(
          'RubberGlitterTexture(density: 0.6, stars: false)\n'
          'RubberSprinklesTexture(density: 1.4, colors: [Color(0xFFFF5FA8), Color(0xFFFFE066)])\n'
          'RubberPolkaTexture(spacing: 14, radius: 2.4, drift: false)\n'
          'RubberStripesTexture(width: 6, gap: 8, angle: 0.8)\n'
          'RubberMarbleTexture(veins: 8)\n'
          'RubberGrainTexture(density: 2)',
        ),
        const DocHeading(
          id: 'custom',
          title: 'Painting your own',
          intro:
              'RubberTexture.custom gives you the canvas, the size, the time, the cursor tilt and whether the '
              'rubber is dark. Paint is clipped to the rubber.',
        ),
        _Showcase(texture: heartsTexture, code: _heartsCode),
        const DocHeading(
          id: 'layered',
          title: 'Layering textures',
          intro: 'Stack any textures, the first painted at the bottom.',
        ),
        _Showcase(texture: bubblyGlitter, code: _layeredCode),
        const ApiReference(files: ['rubber_surface.dart']),
      ],
    );
  }
}

class _TexturePicker extends StatelessWidget {
  const _TexturePicker();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final scope = DocsSettingsScope.of(context);
    final current = scope.settings.texture;
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        for (var i = 0; i < textureChoices.length; i++)
          SizedBox(
            width: 150,
            height: 96,
            child: RubberPressable(
              color: RubberColor.palette[i % RubberColor.palette.length],
              texture: textureChoices[i].texture,
              padding: const EdgeInsets.all(12),
              semanticLabel: 'Use ${textureChoices[i].name}',
              onPressed: () => scope.update((s) => s.copyWith(texture: i)),
              child: Stack(
                children: [
                  if (i == current)
                    const Align(alignment: Alignment.topRight, child: RubberIcon(RubberIcons.circleCheck, size: 18)),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      textureChoices[i].name,
                      style: theme.typography.small.copyWith(
                        color: RubberColor.palette[i % RubberColor.palette.length].on,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Showcase extends StatelessWidget {
  const _Showcase({required this.texture, required this.code});

  final RubberTexture texture;
  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final tile = SizedBox(
      height: 150,
      child: RubberBody(
        color: theme.primary,
        texture: texture,
        child: Center(
          child: Text('Poke me', style: theme.typography.large.copyWith(color: theme.primary.on)),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 700) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [tile, const SizedBox(height: 16), CodeBlock(code, collapsedLines: null)],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 220, child: tile),
            const SizedBox(width: 20),
            Expanded(child: CodeBlock(code, collapsedLines: null)),
          ],
        );
      },
    );
  }
}
