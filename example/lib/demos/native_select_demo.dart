import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo nativeSelectDemo = Demo(
  name: 'Native Select',
  group: 'Forms',
  description:
      'A simple, lightweight select styled like a text field. Click it for a plain rubber list with a '
      'highlight that slides between options, or focus it and press the arrow keys to change the value without '
      'opening it, just like a native select.',
  builder: _build,
);

Widget _build(BuildContext context) => const _NativeSelectDemo();

class _NativeSelectDemo extends StatefulWidget {
  const _NativeSelectDemo();

  @override
  State<_NativeSelectDemo> createState() => _NativeSelectDemoState();
}

class _NativeSelectDemoState extends State<_NativeSelectDemo> {
  String? _fruit;
  String _zone = 'cet';
  String? _priority;
  bool _submitted = false;

  static const _fruits = <RubberNativeSelectEntry<String>>[
    RubberNativeSelectOption(value: 'apple', label: 'Apple'),
    RubberNativeSelectOption(value: 'banana', label: 'Banana'),
    RubberNativeSelectOption(value: 'blueberry', label: 'Blueberry'),
    RubberNativeSelectOption(value: 'durian', label: 'Durian', enabled: false),
    RubberNativeSelectOption(value: 'grapes', label: 'Grapes'),
    RubberNativeSelectOption(value: 'pineapple', label: 'Pineapple'),
  ];

  static const _zones = <RubberNativeSelectEntry<String>>[
    RubberNativeSelectGroup(
      label: 'North America',
      options: [
        RubberNativeSelectOption(
          value: 'est',
          label: 'Eastern Standard Time (EST)',
        ),
        RubberNativeSelectOption(
          value: 'cst',
          label: 'Central Standard Time (CST)',
        ),
        RubberNativeSelectOption(
          value: 'mst',
          label: 'Mountain Standard Time (MST)',
        ),
        RubberNativeSelectOption(
          value: 'pst',
          label: 'Pacific Standard Time (PST)',
        ),
      ],
    ),
    RubberNativeSelectGroup(
      label: 'Europe & Africa',
      options: [
        RubberNativeSelectOption(
          value: 'gmt',
          label: 'Greenwich Mean Time (GMT)',
        ),
        RubberNativeSelectOption(
          value: 'cet',
          label: 'Central European Time (CET)',
        ),
        RubberNativeSelectOption(
          value: 'eet',
          label: 'Eastern European Time (EET)',
        ),
        RubberNativeSelectOption(
          value: 'cat',
          label: 'Central Africa Time (CAT)',
        ),
      ],
    ),
    RubberNativeSelectGroup(
      label: 'Asia',
      options: [
        RubberNativeSelectOption(
          value: 'ist',
          label: 'India Standard Time (IST)',
        ),
        RubberNativeSelectOption(
          value: 'cst-china',
          label: 'China Standard Time (CST)',
        ),
        RubberNativeSelectOption(
          value: 'jst',
          label: 'Japan Standard Time (JST)',
        ),
      ],
    ),
    RubberNativeSelectGroup(
      label: 'Australia & Pacific',
      options: [
        RubberNativeSelectOption(
          value: 'awst',
          label: 'Australian Western Standard Time (AWST)',
        ),
        RubberNativeSelectOption(
          value: 'aest',
          label: 'Australian Eastern Standard Time (AEST)',
        ),
        RubberNativeSelectOption(
          value: 'nzst',
          label: 'New Zealand Standard Time (NZST)',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final missing = _submitted && _priority == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Fruit picker',
          description:
              'As wide as its longest option. Durian is out of season.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberNativeSelect<String>(
                items: _fruits,
                value: _fruit,
                placeholder: 'Select a fruit',
                semanticLabel: 'Fruit',
                onChanged: (v) => setState(() => _fruit = v),
              ),
              const SizedBox(height: 10),
              DemoCaption(
                _fruit == null ? 'Nothing picked yet.' : 'You picked $_fruit.',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Time zones, with groups',
          description:
              'A long list scrolls; the selected option opens centred.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 340,
              child: RubberNativeSelect<String>(
                items: _zones,
                value: _zone,
                expand: true,
                semanticLabel: 'Time zone',
                onChanged: (v) => setState(() => _zone = v),
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'Validation',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberLabel('Priority', required: true),
              const SizedBox(height: 8),
              RubberNativeSelect<String>(
                items: const [
                  RubberNativeSelectOption(value: 'low', label: 'Low'),
                  RubberNativeSelectOption(value: 'medium', label: 'Medium'),
                  RubberNativeSelectOption(value: 'high', label: 'High'),
                  RubberNativeSelectOption(value: 'urgent', label: 'Urgent'),
                ],
                value: _priority,
                placeholder: 'Choose a priority',
                invalid: missing,
                semanticLabel: 'Priority',
                onChanged: (v) => setState(() => _priority = v),
              ),
              const SizedBox(height: 8),
              if (missing)
                Text(
                  'Please choose a priority.',
                  style: theme.typography.small.copyWith(
                    color: theme.glow
                        ? theme.destructive.colors.first
                        : theme.destructive.deep,
                  ),
                ),
              const SizedBox(height: 10),
              RubberButton(
                size: RubberButtonSize.sm,
                onPressed: () => setState(() => _submitted = true),
                child: const Text('Create ticket'),
              ),
            ],
          ),
        ),
        const DemoSection(
          title: 'Disabled',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberNativeSelect<String>(
              items: [
                RubberNativeSelectOption(
                  value: 'eu',
                  label: 'Europe (Frankfurt)',
                ),
              ],
              value: 'eu',
              onChanged: null,
            ),
          ),
        ),
      ],
    );
  }
}
