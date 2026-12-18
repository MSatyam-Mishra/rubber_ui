import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../../generated/snippets.g.dart';
import '../registry.dart';
import '../shell/docs_nav.dart';
import '../widgets/doc_widgets.dart';

/// Every component as a card, grouped by category.
class ComponentsOverviewPage extends StatelessWidget {
  const ComponentsOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final count = docPages.where((p) => p.isComponent).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeader(
          eyebrow: 'Components',
          title: 'Components',
          lead:
              '$count components made of rubber. Every one squashes, stretches and wobbles, works with the '
              'keyboard, and re-colors with the theme. Pick one to see it live, read its code and its API.',
          badges: [RubberBadge(child: Text('$count components'))],
        ),
        for (final group in componentGroups)
          if (componentsIn(group).isNotEmpty) ...[
            DocHeading(id: group.id, title: group.label, intro: group.description),
            _Grid(pages: componentsIn(group), icon: group.icon),
            const Gap(14),
          ],
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.pages, required this.icon});

  final List<DocPage> pages;
  final RubberIcons icon;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 14.0;
        final cols = ((constraints.maxWidth + gap) / (250 + gap)).floor().clamp(1, 4);
        final width = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final p in pages)
              SizedBox(
                width: width,
                child: _Tile(page: p, icon: icon),
              ),
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.page, required this.icon});

  final DocPage page;
  final RubberIcons icon;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final nav = DocsNav.of(context);
    final examples = demoSnippets[page.demo!.slug]?.length ?? 0;
    final firstSentence = page.description.split(RegExp(r'(?<=\.)\s')).first;
    return RubberItem(
      variant: RubberItemVariant.outline,
      onPressed: () => nav.go(page.slug),
      semanticLabel: page.title,
      leading: SizedBox.square(
        dimension: 38,
        child: RubberBody(
          borderRadius: 12,
          color: theme.secondary,
          texture: RubberTexture.none,
          interactive: false,
          child: Center(child: RubberIcon(icon, size: 18, color: theme.secondary.on)),
        ),
      ),
      title: Text(page.title, style: const TextStyle(fontWeight: FontWeight.w700)),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(firstSentence, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 6),
          Text(
            '$examples examples',
            style: theme.typography.small.copyWith(color: theme.focusRing, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
