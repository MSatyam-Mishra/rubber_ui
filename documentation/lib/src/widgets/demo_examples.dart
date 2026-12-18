import 'package:flutter/widgets.dart';
import 'package:rubber_ui_example/gallery.dart';

import '../../generated/snippets.g.dart';
import '../registry.dart';
import 'example_card.dart';

/// Builds an example-gallery demo with every DemoSection shown as an
/// [ExampleCard]: a live preview plus the generated code behind it.
class DemoExamples extends StatelessWidget {
  const DemoExamples({super.key, required this.demo});

  final Demo demo;

  @override
  Widget build(BuildContext context) {
    final snippets = {for (final s in demoSnippets[demo.slug] ?? const []) s.title: s};
    return DemoSectionHost(
      builder: (context, section) => ExampleCard(
        id: slugify(section.title),
        title: section.title,
        description: section.description,
        preview: section.child,
        code: snippets[section.title]?.code,
      ),
      child: Builder(builder: demo.builder),
    );
  }
}
