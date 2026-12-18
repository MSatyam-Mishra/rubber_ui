import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo labelDemo = Demo(
  name: 'Label',
  group: 'Forms',
  description: 'Renders an accessible label associated with a control. Tapping the label focuses its field.',
  builder: _build,
);

Widget _build(BuildContext context) => const _LabelDemo();

class _LabelDemo extends StatefulWidget {
  const _LabelDemo();

  @override
  State<_LabelDemo> createState() => _LabelDemoState();
}

class _LabelDemoState extends State<_LabelDemo> {
  final FocusNode _name = FocusNode();
  bool _terms = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DemoSection(
            title: 'With an input',
            description: 'Click the label to focus the field.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberLabel('Display name', focusNode: _name, required: true),
                const SizedBox(height: 8),
                RubberInput(focusNode: _name, placeholder: 'Rubber Duck'),
              ],
            ),
          ),
          DemoSection(
            title: 'With a checkbox',
            child: Row(
              children: [
                RubberCheckbox(
                  value: _terms,
                  onChanged: (v) => setState(() => _terms = v ?? false),
                ),
                const SizedBox(width: 10),
                RubberLabel(
                  'Accept terms and conditions',
                  onTap: () => setState(() => _terms = !_terms),
                ),
              ],
            ),
          ),
          const DemoSection(
            title: 'Disabled',
            child: RubberLabel('Not available', disabled: true),
          ),
        ],
      ),
    );
  }
}
