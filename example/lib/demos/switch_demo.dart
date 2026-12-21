import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo switchDemo = Demo(
  name: 'Switch',
  group: 'Forms',
  description:
      'A control that toggles between on and off. The rubber ball springs along its well, stretching as '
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
    final theme = RubberTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'With a label',
          description: 'Tap the switch or its label, press Space, or drag the ball across.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberSwitch(
                value: _airplane,
                onChanged: (v) => setState(() => _airplane = v),
                label: const Text('Airplane mode'),
              ),
              const SizedBox(height: 10),
              DemoCaption(
                _airplane
                    ? 'Radios are off. Enjoy the flight.'
                    : 'Radios are on.',
              ),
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
              child: RubberBody(
                color: theme.surface,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Email notifications', style: theme.typography.large),
                    const SizedBox(height: 16),
                    RubberSwitch(
                      value: _marketing,
                      onChanged: (v) => setState(() => _marketing = v),
                      labelBefore: true,
                      expand: true,
                      label: const Text('Marketing emails'),
                      description: const Text(
                        'Receive emails about new products, features, and more.',
                      ),
                    ),
                    const RubberSeparator(margin: 14),
                    const RubberSwitch(
                      value: true,
                      onChanged: null,
                      labelBefore: true,
                      expand: true,
                      label: Text('Security emails'),
                      description: Text(
                        'Receive emails about your account security. Always on.',
                      ),
                    ),
                    const RubberSeparator(margin: 14),
                    RubberSwitch(
                      value: _push,
                      onChanged: (v) => setState(() => _push = v),
                      labelBefore: true,
                      expand: true,
                      label: const Text('Push notifications'),
                      description: const Text(
                        'Get a buzz when someone mentions you.',
                      ),
                    ),
                    const RubberSeparator(margin: 14),
                    RubberSwitch(
                      value: _wobble,
                      onChanged: (v) => setState(() => _wobble = v),
                      labelBefore: true,
                      expand: true,
                      label: const Text('Extra wobble'),
                      description: const Text(
                        'Because everything should jiggle a little.',
                      ),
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
              RubberSwitch(value: false, onChanged: null, label: Text('Off')),
              RubberSwitch(value: true, onChanged: null, label: Text('On')),
            ],
          ),
        ),
        DemoSection(
          title: 'Colors and sizes',
          description: 'Any rubber can fill the well.',
          child: DemoWrap(
            spacing: 22,
            children: [
              RubberSwitch(
                value: _colors[0],
                size: RubberSwitchSize.sm,
                color: RubberColor.lime,
                semanticLabel: 'Lime',
                onChanged: (v) => setState(() => _colors[0] = v),
              ),
              RubberSwitch(
                value: _colors[1],
                color: RubberColor.honey,
                semanticLabel: 'Honey',
                onChanged: (v) => setState(() => _colors[1] = v),
              ),
              RubberSwitch(
                value: _colors[2],
                color: RubberColor.cherry,
                semanticLabel: 'Cherry',
                onChanged: (v) => setState(() => _colors[2] = v),
              ),
              RubberSwitch(
                value: _colors[3],
                size: RubberSwitchSize.lg,
                color: RubberColor.ocean,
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
