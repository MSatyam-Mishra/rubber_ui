import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo toggleDemo = Demo(
  name: 'Toggle',
  group: 'Actions',
  description:
      'A two-state button that can be either on or off. It is a ghost while off; switch it on and '
      'rubber pops in with a splat, stretching, landing and wobbling.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ToggleDemo();

class _ToggleDemo extends StatefulWidget {
  const _ToggleDemo();

  @override
  State<_ToggleDemo> createState() => _ToggleDemoState();
}

class _ToggleDemoState extends State<_ToggleDemo> {
  bool _bold = true;
  bool _italic = false;
  bool _underline = false;
  bool _star = false;
  bool _heart = true;
  bool _bookmarked = false;
  bool _textItalic = true;
  final List<bool> _sizes = [false, true, false];

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Text toolbar',
          description: 'Each toggle styles the preview below.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RubberToggle(
                    pressed: _bold,
                    semanticLabel: 'Bold',
                    icon: const RubberIcon(RubberIcons.bold),
                    onPressedChanged: (v) => setState(() => _bold = v),
                  ),
                  const SizedBox(width: 6),
                  RubberToggle(
                    pressed: _italic,
                    semanticLabel: 'Italic',
                    icon: const RubberIcon(RubberIcons.italic),
                    onPressedChanged: (v) => setState(() => _italic = v),
                  ),
                  const SizedBox(width: 6),
                  RubberToggle(
                    pressed: _underline,
                    semanticLabel: 'Underline',
                    icon: const RubberIcon(RubberIcons.underline),
                    onPressedChanged: (v) => setState(() => _underline = v),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'The quick brown fox jumps over the wobbly rubber dog.',
                style: theme.typography.large.copyWith(
                  fontWeight: _bold ? FontWeight.w800 : FontWeight.w400,
                  fontStyle: _italic ? FontStyle.italic : FontStyle.normal,
                  decoration: _underline
                      ? TextDecoration.underline
                      : TextDecoration.none,
                  decorationColor: theme.foreground,
                ),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Outline',
          description: 'See-through rubber while off.',
          child: DemoWrap(
            spacing: 8,
            children: [
              RubberToggle(
                pressed: _star,
                variant: RubberToggleVariant.outline,
                semanticLabel: 'Star',
                icon: const RubberIcon(RubberIcons.star),
                onPressedChanged: (v) => setState(() => _star = v),
              ),
              RubberToggle(
                pressed: _heart,
                variant: RubberToggleVariant.outline,
                color: RubberColor.cherry,
                semanticLabel: 'Like',
                icon: const RubberIcon(RubberIcons.heart),
                onPressedChanged: (v) => setState(() => _heart = v),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'With text',
          child: DemoWrap(
            spacing: 10,
            children: [
              RubberToggle(
                pressed: _textItalic,
                icon: const RubberIcon(RubberIcons.italic),
                label: const Text('Italic'),
                onPressedChanged: (v) => setState(() => _textItalic = v),
              ),
              RubberToggle(
                pressed: _bookmarked,
                variant: RubberToggleVariant.outline,
                color: RubberColor.honey,
                icon: const RubberIcon(RubberIcons.star),
                label: Text(_bookmarked ? 'Starred' : 'Star'),
                onPressedChanged: (v) => setState(() => _bookmarked = v),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Sizes',
          child: DemoWrap(
            spacing: 10,
            children: [
              for (var i = 0; i < 3; i++)
                RubberToggle(
                  pressed: _sizes[i],
                  size: RubberToggleSize.values[i],
                  icon: const RubberIcon(RubberIcons.bold),
                  label: Text(const ['Small', 'Medium', 'Large'][i]),
                  onPressedChanged: (v) => setState(() => _sizes[i] = v),
                ),
            ],
          ),
        ),
        const DemoSection(
          title: 'Disabled',
          child: DemoWrap(
            spacing: 10,
            children: [
              RubberToggle(
                pressed: false,
                onPressedChanged: null,
                semanticLabel: 'Underline',
                icon: RubberIcon(RubberIcons.underline),
              ),
              RubberToggle(
                pressed: true,
                onPressedChanged: null,
                icon: RubberIcon(RubberIcons.bold),
                label: Text('Bold'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
