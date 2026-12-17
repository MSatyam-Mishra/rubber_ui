import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo kbdDemo = Demo(
  name: 'Kbd',
  group: 'Actions',
  description: 'Displays a keyboard key or shortcut as a little rubber keycap. Press one: it squishes.',
  builder: _build,
);

Widget _build(BuildContext context) {
  final theme = SlimeTheme.of(context);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(
        title: 'Keys and combinations',
        child: DemoWrap(
          spacing: 22,
          children: [
            const SlimeKbd('Esc'),
            const SlimeKbd.rich(child: SlimeIcon(SlimeIcons.command)),
            SlimeKbdGroup.keys(const ['Ctrl', 'K']),
            SlimeKbdGroup.keys(const ['Ctrl', 'Shift', 'P']),
            SlimeKbdGroup.keys(const ['Alt', 'F4'], separator: null),
          ],
        ),
      ),
      DemoSection(
        title: 'Inline',
        child: Text.rich(
          TextSpan(
            style: theme.textStyle,
            children: [
              const TextSpan(text: 'Use '),
              WidgetSpan(alignment: PlaceholderAlignment.middle, child: SlimeKbdGroup.keys(const ['Ctrl', 'B'])),
              const TextSpan(text: ' to open the command palette, or '),
              const WidgetSpan(alignment: PlaceholderAlignment.middle, child: SlimeKbd('/')),
              const TextSpan(text: ' to search.'),
            ],
          ),
        ),
      ),
    ],
  );
}
