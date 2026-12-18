import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo codeBlockDemo = Demo(
  name: 'Code Block',
  group: 'Display',
  description:
      'Displays highlighted code in a sunken piece of rubber. It wears the theme: the texture and finish '
      'show through, and keywords and types take the hues of the color scheme, so switching either recolors the code.',
  builder: _build,
);

const String _counter = r'''class Counter extends StatefulWidget {
  const Counter({super.key});

  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> {
  int _count = 0; // taps so far

  @override
  Widget build(BuildContext context) {
    return RubberButton(
      onPressed: () => setState(() => _count++),
      child: Text('Squished $_count times'),
    );
  }
}''';

Widget _build(BuildContext context) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DemoSection(
        title: 'Highlighted Dart',
        description:
            'Copy puts the code on the clipboard; wide lines scroll sideways.',
        child: RubberCodeBlock(
          "final theme = RubberThemeData.dark(scheme: RubberScheme.cobalt, texture: RubberTexture.bubbles);\n"
          "RubberApp(theme: theme, home: const Home());",
        ),
      ),
      const DemoSection(
        title: 'File name, line numbers and highlights',
        description: 'A title adds a header with the language; highlightedLines tints lines in the primary color.',
        child: RubberCodeBlock(
          _counter,
          title: 'lib/counter.dart',
          lineNumbers: true,
          highlightedLines: {14, 15},
        ),
      ),
      DemoSection(
        title: 'Other languages',
        description:
            'YAML, JSON and shell commands, or plain text with no colors.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: const [
            RubberCodeBlock(
              'dependencies:\n  rubber_ui: ^0.0.1 # squishy widgets\n  flutter:\n    sdk: flutter',
              language: RubberCodeLanguage.yaml,
              title: 'pubspec.yaml',
            ),
            RubberCodeBlock(
              '{\n  "scheme": "ember",\n  "dark": true,\n  "radius": 16,\n  "texture": null\n}',
              language: RubberCodeLanguage.json,
              title: 'theme.json',
            ),
            RubberCodeBlock(
              '# fetch the package, then run\nflutter pub get && flutter run -d chrome --release',
              language: RubberCodeLanguage.shell,
              title: 'Terminal',
            ),
          ],
        ),
      ),
      const DemoSection(
        title: 'Long code folds',
        description: 'collapsedLines starts long code folded, with a button to unfold it.',
        child: RubberCodeBlock(_counter, collapsedLines: 8),
      ),
      DemoSection(
        title: 'Your own rubber',
        description: 'Give it any RubberColor, texture or finish. The syntax colors adapt to stay readable.',
        child: RubberCodeBlock(
          "RubberColor.gradient([Color(0xFF0B0014), Color(0xFF4B0082)])",
          color: RubberScheme.amethyst.primary,
          texture: RubberTexture.sprinkles,
          finish: RubberFinish.satin,
        ),
      ),
    ],
  );
}
