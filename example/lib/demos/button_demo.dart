import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo buttonDemo = Demo(
  name: 'Button',
  group: 'Actions',
  description: 'Displays a button. Rubber buttons squash when pressed, stretch when you drag past their edge and '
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
                  SlimeButton(onPressed: _tap, child: const Text('Primary')),
                  SlimeButton(variant: SlimeButtonVariant.secondary, onPressed: _tap, child: const Text('Secondary')),
                  SlimeButton(variant: SlimeButtonVariant.outline, onPressed: _tap, child: const Text('Outline')),
                  SlimeButton(variant: SlimeButtonVariant.ghost, onPressed: _tap, child: const Text('Ghost')),
                  SlimeButton(variant: SlimeButtonVariant.destructive, onPressed: _tap, child: const Text('Destructive')),
                  SlimeButton(variant: SlimeButtonVariant.link, onPressed: _tap, child: const Text('Link')),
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
              SlimeButton(size: SlimeButtonSize.sm, onPressed: _tap, child: const Text('Small')),
              SlimeButton(onPressed: _tap, child: const Text('Default')),
              SlimeButton(size: SlimeButtonSize.lg, onPressed: _tap, child: const Text('Large')),
              SlimeButton.icon(
                icon: const SlimeIcon(SlimeIcons.plus),
                semanticLabel: 'Add',
                onPressed: _tap,
              ),
              SlimeButton.icon(
                icon: const SlimeIcon(SlimeIcons.heart),
                semanticLabel: 'Like',
                variant: SlimeButtonVariant.primary,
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
              SlimeButton(
                leading: const SlimeIcon(SlimeIcons.mail),
                onPressed: _tap,
                child: const Text('Login with Email'),
              ),
              SlimeButton(
                variant: SlimeButtonVariant.secondary,
                trailing: const SlimeIcon(SlimeIcons.arrowRight),
                pill: true,
                onPressed: _tap,
                child: const Text('Continue'),
              ),
              SlimeButton(
                loading: _loading,
                onPressed: _save,
                child: Text(_loading ? 'Saving...' : 'Save (2 s)'),
              ),
              const SlimeButton(onPressed: null, child: Text('Disabled')),
            ],
          ),
        ),
        DemoSection(
          title: 'Materials',
          description: 'Any SlimeColor works: presets, two-tone gradients, or a seed color.',
          child: DemoWrap(
            children: [
              for (final (name, color) in [
                ('Lime', SlimeColor.lime),
                ('Ocean', SlimeColor.ocean),
                ('Honey', SlimeColor.honey),
                ('Bubblegum', SlimeColor.bubblegum),
                ('Peach / sky', SlimeColor.twoTone(const Color(0xFFFFB199), const Color(0xFF9CC9FF))),
              ])
                SlimeButton(color: color, onPressed: _tap, child: Text(name)),
            ],
          ),
        ),
      ],
    );
  }
}
