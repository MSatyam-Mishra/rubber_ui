import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo switchDemo = Demo(
  name: 'Switch',
  group: 'Forms',
  description: 'A control that toggles between on and off. The rubber ball springs along its well, stretching as '
      'it flies and squashing flat against the end, while the well fills with rubber behind it. Drag it, flick it '
      'or tap the label.',
  builder: _build,
);

Widget _build(BuildContext context) => const _SwitchDemo();

class _SwitchDemo extends StatefulWidget {
  const _SwitchDemo();

  @override
  State<_SwitchDemo> createState() => _SwitchDemoState();
}

class _SwitchDemoState extends State<_SwitchDemo> {
  bool _airplane = false;
  bool _marketing = false;
  bool _push = true;
  bool _wobble = true;
  final List<bool> _colors = [true, false, true, true];

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'With a label',
          description: 'Tap the switch or its label, press Space, or drag the ball across.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeSwitch(
                value: _airplane,
                onChanged: (v) => setState(() => _airplane = v),
                label: const Text('Airplane mode'),
              ),
              const SizedBox(height: 10),
              DemoCaption(_airplane ? 'Radios are off. Enjoy the flight.' : 'Radios are on.'),
            ],
          ),
        ),
        DemoSection(
          title: 'Settings list',
          description: 'Label first, switch pushed to the end of the row.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SlimeBody(
                color: theme.surface,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Email notifications', style: theme.typography.large),
                    const SizedBox(height: 16),
                    SlimeSwitch(
                      value: _marketing,
                      onChanged: (v) => setState(() => _marketing = v),
                      labelBefore: true,
                      expand: true,
                      label: const Text('Marketing emails'),
                      description: const Text('Receive emails about new products, features, and more.'),
                    ),
                    const SlimeSeparator(margin: 14),
                    const SlimeSwitch(
                      value: true,
                      onChanged: null,
                      labelBefore: true,
                      expand: true,
                      label: Text('Security emails'),
                      description: Text('Receive emails about your account security. Always on.'),
                    ),
                    const SlimeSeparator(margin: 14),
                    SlimeSwitch(
                      value: _push,
                      onChanged: (v) => setState(() => _push = v),
                      labelBefore: true,
                      expand: true,
                      label: const Text('Push notifications'),
                      description: const Text('Get a buzz when someone mentions you.'),
                    ),
                    const SlimeSeparator(margin: 14),
                    SlimeSwitch(
                      value: _wobble,
                      onChanged: (v) => setState(() => _wobble = v),
                      labelBefore: true,
                      expand: true,
                      label: const Text('Extra wobble'),
                      description: const Text('Because everything should jiggle a little.'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const DemoSection(
          title: 'Disabled',
          child: DemoWrap(
            spacing: 28,
            children: [
              SlimeSwitch(value: false, onChanged: null, label: Text('Off')),
              SlimeSwitch(value: true, onChanged: null, label: Text('On')),
            ],
          ),
        ),
        DemoSection(
          title: 'Colors and sizes',
          description: 'Any rubber can fill the well.',
          child: DemoWrap(
            spacing: 22,
            children: [
              SlimeSwitch(
                value: _colors[0],
                size: SlimeSwitchSize.sm,
                color: SlimeColor.lime,
                semanticLabel: 'Lime',
                onChanged: (v) => setState(() => _colors[0] = v),
              ),
              SlimeSwitch(
                value: _colors[1],
                color: SlimeColor.honey,
                semanticLabel: 'Honey',
                onChanged: (v) => setState(() => _colors[1] = v),
              ),
              SlimeSwitch(
                value: _colors[2],
                color: SlimeColor.cherry,
                semanticLabel: 'Cherry',
                onChanged: (v) => setState(() => _colors[2] = v),
              ),
              SlimeSwitch(
                value: _colors[3],
                size: SlimeSwitchSize.lg,
                color: SlimeColor.ocean,
                semanticLabel: 'Ocean',
                onChanged: (v) => setState(() => _colors[3] = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
