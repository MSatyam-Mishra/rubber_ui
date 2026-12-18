import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo nativeSelectDemo = Demo(
  name: 'Native Select',
  group: 'Forms',
  description: 'A simple, lightweight select styled like a text field. Click it for a plain rubber list with a '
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

  static const _fruits = <SlimeNativeSelectEntry<String>>[
    SlimeNativeSelectOption(value: 'apple', label: 'Apple'),
    SlimeNativeSelectOption(value: 'banana', label: 'Banana'),
    SlimeNativeSelectOption(value: 'blueberry', label: 'Blueberry'),
    SlimeNativeSelectOption(value: 'durian', label: 'Durian', enabled: false),
    SlimeNativeSelectOption(value: 'grapes', label: 'Grapes'),
    SlimeNativeSelectOption(value: 'pineapple', label: 'Pineapple'),
  ];

  static const _zones = <SlimeNativeSelectEntry<String>>[
    SlimeNativeSelectGroup(label: 'North America', options: [
      SlimeNativeSelectOption(value: 'est', label: 'Eastern Standard Time (EST)'),
      SlimeNativeSelectOption(value: 'cst', label: 'Central Standard Time (CST)'),
      SlimeNativeSelectOption(value: 'mst', label: 'Mountain Standard Time (MST)'),
      SlimeNativeSelectOption(value: 'pst', label: 'Pacific Standard Time (PST)'),
    ]),
    SlimeNativeSelectGroup(label: 'Europe & Africa', options: [
      SlimeNativeSelectOption(value: 'gmt', label: 'Greenwich Mean Time (GMT)'),
      SlimeNativeSelectOption(value: 'cet', label: 'Central European Time (CET)'),
      SlimeNativeSelectOption(value: 'eet', label: 'Eastern European Time (EET)'),
      SlimeNativeSelectOption(value: 'cat', label: 'Central Africa Time (CAT)'),
    ]),
    SlimeNativeSelectGroup(label: 'Asia', options: [
      SlimeNativeSelectOption(value: 'ist', label: 'India Standard Time (IST)'),
      SlimeNativeSelectOption(value: 'cst-china', label: 'China Standard Time (CST)'),
      SlimeNativeSelectOption(value: 'jst', label: 'Japan Standard Time (JST)'),
    ]),
    SlimeNativeSelectGroup(label: 'Australia & Pacific', options: [
      SlimeNativeSelectOption(value: 'awst', label: 'Australian Western Standard Time (AWST)'),
      SlimeNativeSelectOption(value: 'aest', label: 'Australian Eastern Standard Time (AEST)'),
      SlimeNativeSelectOption(value: 'nzst', label: 'New Zealand Standard Time (NZST)'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final missing = _submitted && _priority == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Fruit picker',
          description: 'As wide as its longest option. Durian is out of season.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeNativeSelect<String>(
                items: _fruits,
                value: _fruit,
                placeholder: 'Select a fruit',
                semanticLabel: 'Fruit',
                onChanged: (v) => setState(() => _fruit = v),
              ),
              const SizedBox(height: 10),
              DemoCaption(_fruit == null ? 'Nothing picked yet.' : 'You picked $_fruit.'),
            ],
          ),
        ),
        DemoSection(
          title: 'Time zones, with groups',
          description: 'A long list scrolls; the selected option opens centred.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 340,
              child: SlimeNativeSelect<String>(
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
              SlimeLabel('Priority', required: true),
              const SizedBox(height: 8),
              SlimeNativeSelect<String>(
                items: const [
                  SlimeNativeSelectOption(value: 'low', label: 'Low'),
                  SlimeNativeSelectOption(value: 'medium', label: 'Medium'),
                  SlimeNativeSelectOption(value: 'high', label: 'High'),
                  SlimeNativeSelectOption(value: 'urgent', label: 'Urgent'),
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
                    color: theme.glow ? theme.destructive.colors.first : theme.destructive.deep,
                  ),
                ),
              const SizedBox(height: 10),
              SlimeButton(
                size: SlimeButtonSize.sm,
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
            child: SlimeNativeSelect<String>(
              items: [SlimeNativeSelectOption(value: 'eu', label: 'Europe (Frankfurt)')],
              value: 'eu',
              onChanged: null,
            ),
          ),
        ),
      ],
    );
  }
}
