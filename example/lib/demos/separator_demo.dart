import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo separatorDemo = Demo(
  name: 'Separator',
  group: 'Display',
  description:
      'Visually or semantically separates content. A groove pressed into the page that behaves like a '
      'taut cord: sweep the pointer across it and it wobbles.',
  builder: _build,
);

Widget _build(BuildContext context) {
  final theme = RubberTheme.of(context);
  final type = theme.typography;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(
        title: 'Horizontal and vertical',
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rubber UI', style: type.large),
              const SizedBox(height: 2),
              Text('Rubber components for Flutter.', style: type.muted),
              const RubberSeparator(margin: 12),
              SizedBox(
                height: 22,
                child: Row(
                  children: [
                    Text('Blog', style: type.body),
                    const RubberSeparator(axis: Axis.vertical, margin: 10),
                    Text('Docs', style: type.body),
                    const RubberSeparator(axis: Axis.vertical, margin: 10),
                    Text('Source', style: type.body),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const DemoSection(
        title: 'With a label',
        child: SizedBox(
          width: 380,
          child: RubberSeparator(label: Text('OR CONTINUE WITH')),
        ),
      ),
    ],
  );
}
