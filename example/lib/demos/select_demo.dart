import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo selectDemo = Demo(
  name: 'Select',
  group: 'Forms',
  description:
      'Displays a list of options to pick from, triggered by a rubber well. The list pops out as a wobbly '
      'panel and a single goo blob slides to whatever the pointer or the arrow keys highlight; typing a letter '
      'jumps to the matching option.',
  builder: _build,
);

Widget _build(BuildContext context) => const _SelectDemo();

const _fruits = <RubberSelectEntry<String>>[
  RubberSelectGroup(
    label: 'Fruits',
    items: [
      RubberSelectItem(value: 'apple', label: 'Apple'),
      RubberSelectItem(value: 'banana', label: 'Banana'),
      RubberSelectItem(value: 'blueberry', label: 'Blueberry'),
      RubberSelectItem(value: 'grapes', label: 'Grapes'),
      RubberSelectItem(value: 'pineapple', label: 'Pineapple'),
    ],
  ),
];

const _timezones = <RubberSelectEntry<String>>[
  RubberSelectGroup(
    label: 'North America',
    items: [
      RubberSelectItem(value: 'est', label: 'Eastern Standard Time (EST)'),
      RubberSelectItem(value: 'cst', label: 'Central Standard Time (CST)'),
      RubberSelectItem(value: 'mst', label: 'Mountain Standard Time (MST)'),
      RubberSelectItem(value: 'pst', label: 'Pacific Standard Time (PST)'),
      RubberSelectItem(value: 'akst', label: 'Alaska Standard Time (AKST)'),
      RubberSelectItem(value: 'hst', label: 'Hawaii Standard Time (HST)'),
    ],
  ),
  RubberSelectSeparator(),
  RubberSelectGroup(
    label: 'Europe & Africa',
    items: [
      RubberSelectItem(value: 'gmt', label: 'Greenwich Mean Time (GMT)'),
      RubberSelectItem(value: 'cet', label: 'Central European Time (CET)'),
      RubberSelectItem(value: 'eet', label: 'Eastern European Time (EET)'),
      RubberSelectItem(
        value: 'west',
        label: 'Western European Summer Time (WEST)',
      ),
      RubberSelectItem(value: 'cat', label: 'Central Africa Time (CAT)'),
      RubberSelectItem(value: 'eat', label: 'East Africa Time (EAT)'),
    ],
  ),
  RubberSelectSeparator(),
  RubberSelectGroup(
    label: 'Asia',
    items: [
      RubberSelectItem(value: 'msk', label: 'Moscow Time (MSK)'),
      RubberSelectItem(value: 'ist', label: 'India Standard Time (IST)'),
      RubberSelectItem(value: 'cst_china', label: 'China Standard Time (CST)'),
      RubberSelectItem(value: 'jst', label: 'Japan Standard Time (JST)'),
      RubberSelectItem(value: 'kst', label: 'Korea Standard Time (KST)'),
      RubberSelectItem(
        value: 'wita',
        label: 'Indonesia Central Standard Time (WITA)',
      ),
    ],
  ),
  RubberSelectSeparator(),
  RubberSelectGroup(
    label: 'Australia & Pacific',
    items: [
      RubberSelectItem(
        value: 'awst',
        label: 'Australian Western Standard Time (AWST)',
      ),
      RubberSelectItem(
        value: 'acst',
        label: 'Australian Central Standard Time (ACST)',
      ),
      RubberSelectItem(
        value: 'aest',
        label: 'Australian Eastern Standard Time (AEST)',
      ),
      RubberSelectItem(
        value: 'nzst',
        label: 'New Zealand Standard Time (NZST)',
      ),
      RubberSelectItem(value: 'fjt', label: 'Fiji Time (FJT)'),
    ],
  ),
  RubberSelectSeparator(),
  RubberSelectGroup(
    label: 'South America',
    items: [
      RubberSelectItem(value: 'art', label: 'Argentina Time (ART)'),
      RubberSelectItem(value: 'bot', label: 'Bolivia Time (BOT)'),
      RubberSelectItem(value: 'brt', label: 'Brasilia Time (BRT)'),
      RubberSelectItem(value: 'clt', label: 'Chile Standard Time (CLT)'),
    ],
  ),
];

class _SelectDemo extends StatefulWidget {
  const _SelectDemo();

  @override
  State<_SelectDemo> createState() => _SelectDemoState();
}

class _SelectDemoState extends State<_SelectDemo> {
  String? _fruit;
  String? _timezone = 'cet';
  String _theme = 'system';
  String? _seasonal;
  String? _required;
  bool _submitted = false;
  String _notify = 'mentions';
  String _digest = 'weekly';
  String? _saved;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final invalid = _submitted && _required == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Default',
          description: 'Click, or focus it and press Enter, Space or an arrow key. Typing a letter jumps to it.',
          child: Wrap(
            spacing: 16,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RubberSelect<String>(
                width: 200,
                placeholder: 'Select a fruit',
                items: _fruits,
                value: _fruit,
                onChanged: (v) => setState(() => _fruit = v),
              ),
              DemoCaption(
                _fruit == null ? 'Nothing picked yet' : 'Picked: $_fruit',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Scrollable, with groups',
          description: 'A long list scrolls inside the panel and opens scrolled to the current choice.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberSelect<String>(
              width: 300,
              placeholder: 'Select a timezone',
              items: _timezones,
              value: _timezone,
              onChanged: (v) => setState(() => _timezone = v),
            ),
          ),
        ),
        DemoSection(
          title: 'With icons',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberSelect<String>(
              width: 200,
              items: const [
                RubberSelectItem(
                  value: 'light',
                  label: 'Light',
                  leading: RubberIcon(RubberIcons.sun),
                ),
                RubberSelectItem(
                  value: 'dark',
                  label: 'Dark',
                  leading: RubberIcon(RubberIcons.moon),
                ),
                RubberSelectItem(
                  value: 'system',
                  label: 'System',
                  leading: RubberIcon(RubberIcons.settings),
                ),
              ],
              value: _theme,
              onChanged: (v) => setState(() => _theme = v),
            ),
          ),
        ),
        DemoSection(
          title: 'States',
          description:
              'Disabled options, a disabled select, and a validation error.',
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              RubberSelect<String>(
                width: 200,
                placeholder: 'In season only',
                items: const [
                  RubberSelectItem(value: 'cherries', label: 'Cherries'),
                  RubberSelectItem(
                    value: 'mango',
                    label: 'Mango (out of season)',
                    enabled: false,
                  ),
                  RubberSelectItem(value: 'peaches', label: 'Peaches'),
                  RubberSelectItem(
                    value: 'plums',
                    label: 'Plums (sold out)',
                    enabled: false,
                  ),
                  RubberSelectItem(
                    value: 'strawberries',
                    label: 'Strawberries',
                  ),
                ],
                value: _seasonal,
                onChanged: (v) => setState(() => _seasonal = v),
              ),
              const RubberSelect<String>(
                width: 160,
                enabled: false,
                placeholder: 'Disabled',
                items: _fruits,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RubberSelect<String>(
                        width: 180,
                        invalid: invalid,
                        placeholder: 'Pick a size',
                        items: const [
                          RubberSelectItem(value: 's', label: 'Small'),
                          RubberSelectItem(value: 'm', label: 'Medium'),
                          RubberSelectItem(value: 'l', label: 'Large'),
                        ],
                        value: _required,
                        onChanged: (v) => setState(() => _required = v),
                      ),
                      const SizedBox(width: 10),
                      RubberButton(
                        size: RubberButtonSize.sm,
                        variant: RubberButtonVariant.secondary,
                        onPressed: () => setState(() => _submitted = true),
                        child: const Text('Submit'),
                      ),
                    ],
                  ),
                  if (invalid) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Please pick a size.',
                      style: theme.typography.small.copyWith(
                        color: theme.destructive.deep,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'In a form',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FormRow(
                  label: 'Notify me about',
                  child: RubberSelect<String>(
                    width: null,
                    items: const [
                      RubberSelectItem(value: 'all', label: 'All new messages'),
                      RubberSelectItem(
                        value: 'mentions',
                        label: 'Direct messages and mentions',
                      ),
                      RubberSelectItem(value: 'none', label: 'Nothing'),
                    ],
                    value: _notify,
                    onChanged: (v) => setState(() => _notify = v),
                  ),
                ),
                const SizedBox(height: 12),
                _FormRow(
                  label: 'Email digest',
                  child: RubberSelect<String>(
                    width: null,
                    items: const [
                      RubberSelectItem(value: 'daily', label: 'Every day'),
                      RubberSelectItem(value: 'weekly', label: 'Every week'),
                      RubberSelectItem(value: 'monthly', label: 'Every month'),
                      RubberSelectSeparator(),
                      RubberSelectItem(value: 'never', label: 'Never'),
                    ],
                    value: _digest,
                    onChanged: (v) => setState(() => _digest = v),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    RubberButton(
                      onPressed: () =>
                          setState(() => _saved = '$_notify / $_digest'),
                      child: const Text('Save preferences'),
                    ),
                    const SizedBox(width: 14),
                    if (_saved != null)
                      Flexible(child: DemoCaption('Saved: $_saved')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FormRow extends StatelessWidget {
  const _FormRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 140, child: RubberLabel(label)),
        Expanded(child: child),
      ],
    );
  }
}
