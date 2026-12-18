import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../../generated/api.g.dart';
import '../../generated/snippets.g.dart';
import '../data/models.dart';
import '../registry.dart';
import '../widgets/api_reference.dart';
import '../widgets/code_block.dart';
import '../widgets/demo_examples.dart';
import '../widgets/doc_text.dart';
import '../widgets/doc_widgets.dart';

/// The page of one component: header, installation, live examples with
/// their code, and the generated API reference.
class ComponentPage extends StatelessWidget {
  const ComponentPage({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) {
    final page = pageForSlug(slug)!;
    final demo = page.demo!;
    final examples = demoSnippets[demo.slug]?.length ?? 0;
    final widgets = [
      for (final f in page.apiFiles)
        ...?apiEntries[f]?.where((e) => e.kind == ApiKind.widget || e.kind == ApiKind.function).map((e) => e.name),
    ];
    final mainFile = page.apiFiles.first;
    final folder = mainFile.startsWith('rubber_') ? 'foundation' : 'components';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeader(
          eyebrow: page.group.label,
          title: page.title,
          lead: demo.description,
          badges: [RubberBadge(variant: RubberBadgeVariant.secondary, child: Text('$examples examples'))],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MonoBadge('lib/src/$folder/$mainFile', icon: RubberIcons.file),
            for (final w in widgets.take(6)) MonoBadge(w),
            if (widgets.length > 6) MonoBadge('+${widgets.length - 6} more'),
          ],
        ),
        const Gap(10),
        const DocHeading(
          id: 'installation',
          title: 'Installation',
          intro:
              'Every component ships in the one package. Add rubber_ui to your app (see Installation) '
              'and import it:',
        ),
        const CodeBlock("import 'package:rubber_ui/rubber_ui.dart';", collapsedLines: null),
        const Gap(8),
        const Prose(
          'Components need a `RubberTheme` above them: wrap your app in `RubberApp`, or put a `RubberTheme` '
          'above your own `WidgetsApp`. Each example below is live. Flip to **Code** to see the exact source '
          'running in the preview.',
        ),
        const DocHeading(id: 'examples', title: 'Examples'),
        DemoExamples(demo: demo),
        ApiReference(files: page.apiFiles),
      ],
    );
  }
}
