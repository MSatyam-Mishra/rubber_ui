import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import '../widgets/api_reference.dart';
import '../widgets/code_block.dart';
import '../widgets/doc_widgets.dart';

class IconsPage extends StatefulWidget {
  const IconsPage({super.key});

  static const List<DocSectionRef> sections = [
    DocSectionRef('usage', 'Usage'),
    DocSectionRef('gallery', 'All icons'),
    DocSectionRef('api', 'API reference'),
  ];

  @override
  State<IconsPage> createState() => _IconsPageState();
}

class _IconsPageState extends State<IconsPage> {
  String _query = '';
  double _size = 22;
  double _stroke = 2;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final q = _query.trim().toLowerCase();
    final icons = [
      for (final icon in RubberIcons.values)
        if (q.isEmpty || icon.name.toLowerCase().contains(q)) icon,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeader(
          eyebrow: 'Foundations',
          title: 'Icons',
          lead:
              'A set of ${RubberIcons.values.length} line icons drawn with paths, so there is no icon font to '
              'load. They take the color and size of the surrounding IconTheme, or your own.',
          badges: [RubberBadge(child: Text('${RubberIcons.values.length} icons'))],
        ),
        const DocHeading(id: 'usage', title: 'Usage'),
        const CodeBlock(
          'const RubberIcon(RubberIcons.sparkles)\n'
          'RubberIcon(RubberIcons.heart, size: 28, color: theme.destructive.base, strokeWidth: 2.4)\n'
          '\n'
          '// Most components take icons as widgets:\n'
          "RubberButton(leading: const RubberIcon(RubberIcons.mail), child: const Text('Email'))",
        ),
        const DocHeading(id: 'gallery', title: 'All icons', intro: 'Click an icon to copy its name.'),
        Wrap(
          spacing: 18,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 300,
              child: RubberInput(
                placeholder: 'Search icons...',
                leading: const RubberIcon(RubberIcons.search, size: 16),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            SizedBox(
              width: 220,
              child: Row(
                children: [
                  Text('Size', style: theme.typography.small),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RubberSlider(
                      value: _size,
                      min: 14,
                      max: 36,
                      step: 1,
                      onChanged: (v) => setState(() => _size = v),
                      semanticLabel: 'Icon size',
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 220,
              child: Row(
                children: [
                  Text('Stroke', style: theme.typography.small),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RubberSlider(
                      value: _stroke,
                      min: 1,
                      max: 3,
                      onChanged: (v) => setState(() => _stroke = v),
                      semanticLabel: 'Stroke width',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Gap(20),
        if (icons.isEmpty)
          RubberEmpty(
            media: const RubberIcon(RubberIcons.search, size: 28),
            title: const Text('No icons found'),
            description: Text('Nothing matches "$_query".'),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;
              final cols = ((constraints.maxWidth + gap) / (118 + gap)).floor().clamp(2, 8);
              final width = (constraints.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final icon in icons)
                    SizedBox(
                      width: width,
                      height: 96,
                      child: _IconTile(icon: icon, size: _size, stroke: _stroke),
                    ),
                ],
              );
            },
          ),
        const ApiReference(files: ['rubber_icons.dart']),
      ],
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.size, required this.stroke});

  final RubberIcons icon;
  final double size;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final code = 'RubberIcons.${icon.name}';
    return Semantics(
      button: true,
      label: 'Copy ${icon.name}',
      child: GestureDetector(
        onTap: () => copyToClipboard(context, code, message: 'Copied $code'),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: RubberBody(
            color: theme.surface,
            texture: RubberTexture.none,
            alive: false,
            elevation: 0.5,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RubberIcon(icon, size: size, strokeWidth: stroke),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    icon.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: monoStyle(theme, size: 11, color: theme.mutedForeground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
