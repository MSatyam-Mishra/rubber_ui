import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo checkboxDemo = Demo(
  name: 'Checkbox',
  group: 'Forms',
  description:
      'A control that toggles between checked and not checked. A glossy rubber cap pops into the well '
      'and the check mark draws itself as it lands.',
  builder: _build,
);

Widget _build(BuildContext context) => const _CheckboxDemo();

class _CheckboxDemo extends StatefulWidget {
  const _CheckboxDemo();

  @override
  State<_CheckboxDemo> createState() => _CheckboxDemoState();
}

class _CheckboxDemoState extends State<_CheckboxDemo> {
  bool _terms = true;
  bool _news = false;
  final Map<String, bool> _toppings = {
    'Sprinkles': true,
    'Glitter': false,
    'Bubbles': true,
  };

  bool? get _all {
    final values = _toppings.values;
    if (values.every((v) => v)) return true;
    if (values.every((v) => !v)) return false;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'With label and description',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberCheckbox(
                value: _terms,
                onChanged: (v) => setState(() => _terms = v!),
                label: const Text('Accept terms and conditions'),
                description: const Text(
                  'You agree to our Terms of Service and Privacy Policy.',
                ),
              ),
              const SizedBox(height: 16),
              RubberCheckbox(
                value: _news,
                onChanged: (v) => setState(() => _news = v!),
                label: const Text('Send me the rubber newsletter'),
              ),
              const SizedBox(height: 16),
              const RubberCheckbox(
                value: true,
                onChanged: null,
                label: Text('Disabled (checked)'),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Indeterminate',
          description:
              'The parent shows a dash when only some children are checked.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberCheckbox(
                value: _all,
                tristate: true,
                onChanged: (v) => setState(() {
                  final next = _all != true;
                  for (final k in _toppings.keys) {
                    _toppings[k] = next;
                  }
                }),
                label: const Text('All toppings'),
              ),
              for (final k in _toppings.keys)
                Padding(
                  padding: const EdgeInsets.only(left: 32, top: 12),
                  child: RubberCheckbox(
                    value: _toppings[k],
                    onChanged: (v) => setState(() => _toppings[k] = v!),
                    label: Text(k),
                  ),
                ),
            ],
          ),
        ),
        DemoSection(
          title: 'Colors and sizes',
          child: DemoWrap(
            spacing: 18,
            children: [
              RubberCheckbox(
                value: true,
                onChanged: (_) {},
                color: RubberColor.lime,
                size: 18,
              ),
              RubberCheckbox(
                value: true,
                onChanged: (_) {},
                color: RubberColor.honey,
              ),
              RubberCheckbox(
                value: true,
                onChanged: (_) {},
                color: RubberColor.cherry,
                size: 28,
              ),
              RubberCheckbox(
                value: true,
                onChanged: (_) {},
                color: RubberColor.ocean,
                size: 34,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
