import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo buttonDemo = Demo(
  name: 'Button',
  group: 'Actions',
  description:
      'Displays a button. Rubber buttons squash when pressed, stretch when you drag past their edge and '
      'wobble back. Ghost and outline buttons fill in on hover; links twang like a plucked rubber band.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ButtonDemo();

class _ButtonDemo extends StatefulWidget {
  const _ButtonDemo();

  @override
  State<_ButtonDemo> createState() => _ButtonDemoState();
}

class _ButtonDemoState extends State<_ButtonDemo> {
  int _clicks = 0;
  bool _loading = false;

  void _tap() => setState(() => _clicks++);

  Future<void> _save() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Variants',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DemoWrap(
                children: [
                  RubberButton(onPressed: _tap, child: const Text('Primary')),
                  RubberButton(
                    variant: RubberButtonVariant.secondary,
                    onPressed: _tap,
                    child: const Text('Secondary'),
                  ),
                  RubberButton(
                    variant: RubberButtonVariant.outline,
                    onPressed: _tap,
                    child: const Text('Outline'),
                  ),
                  RubberButton(
                    variant: RubberButtonVariant.ghost,
                    onPressed: _tap,
                    child: const Text('Ghost'),
                  ),
                  RubberButton(
                    variant: RubberButtonVariant.destructive,
                    onPressed: _tap,
                    child: const Text('Destructive'),
                  ),
                  RubberButton(
                    variant: RubberButtonVariant.link,
                    onPressed: _tap,
                    child: const Text('Link'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DemoCaption('Pressed $_clicks times.'),
            ],
          ),
        ),
        DemoSection(
          title: 'Sizes',
          child: DemoWrap(
            children: [
              RubberButton(
                size: RubberButtonSize.sm,
                onPressed: _tap,
                child: const Text('Small'),
              ),
              RubberButton(onPressed: _tap, child: const Text('Default')),
              RubberButton(
                size: RubberButtonSize.lg,
                onPressed: _tap,
                child: const Text('Large'),
              ),
              RubberButton.icon(
                icon: const RubberIcon(RubberIcons.plus),
                semanticLabel: 'Add',
                onPressed: _tap,
              ),
              RubberButton.icon(
                icon: const RubberIcon(RubberIcons.heart),
                semanticLabel: 'Like',
                variant: RubberButtonVariant.primary,
                pill: true,
                onPressed: _tap,
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'With icons, pill, loading and disabled',
          child: DemoWrap(
            children: [
              RubberButton(
                leading: const RubberIcon(RubberIcons.mail),
                onPressed: _tap,
                child: const Text('Login with Email'),
              ),
              RubberButton(
                variant: RubberButtonVariant.secondary,
                trailing: const RubberIcon(RubberIcons.arrowRight),
                pill: true,
                onPressed: _tap,
                child: const Text('Continue'),
              ),
              RubberButton(
                loading: _loading,
                onPressed: _save,
                child: Text(_loading ? 'Saving...' : 'Save (2 s)'),
              ),
              const RubberButton(onPressed: null, child: Text('Disabled')),
            ],
          ),
        ),
        DemoSection(
          title: 'Materials',
          description: 'Any RubberColor works: presets, two-tone gradients, or a seed color.',
          child: DemoWrap(
            children: [
              for (final (name, color) in [
                ('Lime', RubberColor.lime),
                ('Ocean', RubberColor.ocean),
                ('Honey', RubberColor.honey),
                ('Bubblegum', RubberColor.bubblegum),
                (
                  'Peach / sky',
                  RubberColor.twoTone(
                    const Color(0xFFFFB199),
                    const Color(0xFF9CC9FF),
                  ),
                ),
              ])
                RubberButton(color: color, onPressed: _tap, child: Text(name)),
            ],
          ),
        ),
      ],
    );
  }
}
