import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo toggleDemo = Demo(
  name: 'Toggle',
  group: 'Actions',
  description: 'A two-state button that can be either on or off. It is a ghost while off; switch it on and '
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
    final theme = SlimeTheme.of(context);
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
                  SlimeToggle(
                    pressed: _bold,
                    semanticLabel: 'Bold',
                    icon: const SlimeIcon(SlimeIcons.bold),
                    onPressedChanged: (v) => setState(() => _bold = v),
                  ),
                  const SizedBox(width: 6),
                  SlimeToggle(
                    pressed: _italic,
                    semanticLabel: 'Italic',
                    icon: const SlimeIcon(SlimeIcons.italic),
                    onPressedChanged: (v) => setState(() => _italic = v),
                  ),
                  const SizedBox(width: 6),
                  SlimeToggle(
                    pressed: _underline,
                    semanticLabel: 'Underline',
                    icon: const SlimeIcon(SlimeIcons.underline),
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
                  decoration: _underline ? TextDecoration.underline : TextDecoration.none,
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
              SlimeToggle(
                pressed: _star,
                variant: SlimeToggleVariant.outline,
                semanticLabel: 'Star',
                icon: const SlimeIcon(SlimeIcons.star),
                onPressedChanged: (v) => setState(() => _star = v),
              ),
              SlimeToggle(
                pressed: _heart,
                variant: SlimeToggleVariant.outline,
                color: SlimeColor.cherry,
                semanticLabel: 'Like',
                icon: const SlimeIcon(SlimeIcons.heart),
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
              SlimeToggle(
                pressed: _textItalic,
                icon: const SlimeIcon(SlimeIcons.italic),
                label: const Text('Italic'),
                onPressedChanged: (v) => setState(() => _textItalic = v),
              ),
              SlimeToggle(
                pressed: _bookmarked,
                variant: SlimeToggleVariant.outline,
                color: SlimeColor.honey,
                icon: const SlimeIcon(SlimeIcons.star),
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
                SlimeToggle(
                  pressed: _sizes[i],
                  size: SlimeToggleSize.values[i],
                  icon: const SlimeIcon(SlimeIcons.bold),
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
              SlimeToggle(pressed: false, onPressedChanged: null, semanticLabel: 'Underline', icon: SlimeIcon(SlimeIcons.underline)),
              SlimeToggle(pressed: true, onPressedChanged: null, icon: SlimeIcon(SlimeIcons.bold), label: Text('Bold')),
            ],
          ),
        ),
      ],
    );
  }
}
