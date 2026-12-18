import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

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

const _fruits = <SlimeSelectEntry<String>>[
  SlimeSelectGroup(
    label: 'Fruits',
    items: [
      SlimeSelectItem(value: 'apple', label: 'Apple'),
      SlimeSelectItem(value: 'banana', label: 'Banana'),
      SlimeSelectItem(value: 'blueberry', label: 'Blueberry'),
      SlimeSelectItem(value: 'grapes', label: 'Grapes'),
      SlimeSelectItem(value: 'pineapple', label: 'Pineapple'),
    ],
  ),
];

const _timezones = <SlimeSelectEntry<String>>[
  SlimeSelectGroup(
    label: 'North America',
    items: [
      SlimeSelectItem(value: 'est', label: 'Eastern Standard Time (EST)'),
      SlimeSelectItem(value: 'cst', label: 'Central Standard Time (CST)'),
      SlimeSelectItem(value: 'mst', label: 'Mountain Standard Time (MST)'),
      SlimeSelectItem(value: 'pst', label: 'Pacific Standard Time (PST)'),
      SlimeSelectItem(value: 'akst', label: 'Alaska Standard Time (AKST)'),
      SlimeSelectItem(value: 'hst', label: 'Hawaii Standard Time (HST)'),
    ],
  ),
  SlimeSelectSeparator(),
  SlimeSelectGroup(
    label: 'Europe & Africa',
    items: [
      SlimeSelectItem(value: 'gmt', label: 'Greenwich Mean Time (GMT)'),
      SlimeSelectItem(value: 'cet', label: 'Central European Time (CET)'),
      SlimeSelectItem(value: 'eet', label: 'Eastern European Time (EET)'),
      SlimeSelectItem(value: 'west', label: 'Western European Summer Time (WEST)'),
      SlimeSelectItem(value: 'cat', label: 'Central Africa Time (CAT)'),
      SlimeSelectItem(value: 'eat', label: 'East Africa Time (EAT)'),
    ],
  ),
  SlimeSelectSeparator(),
  SlimeSelectGroup(
    label: 'Asia',
    items: [
      SlimeSelectItem(value: 'msk', label: 'Moscow Time (MSK)'),
      SlimeSelectItem(value: 'ist', label: 'India Standard Time (IST)'),
      SlimeSelectItem(value: 'cst_china', label: 'China Standard Time (CST)'),
      SlimeSelectItem(value: 'jst', label: 'Japan Standard Time (JST)'),
      SlimeSelectItem(value: 'kst', label: 'Korea Standard Time (KST)'),
      SlimeSelectItem(value: 'wita', label: 'Indonesia Central Standard Time (WITA)'),
    ],
  ),
  SlimeSelectSeparator(),
  SlimeSelectGroup(
    label: 'Australia & Pacific',
    items: [
      SlimeSelectItem(value: 'awst', label: 'Australian Western Standard Time (AWST)'),
      SlimeSelectItem(value: 'acst', label: 'Australian Central Standard Time (ACST)'),
      SlimeSelectItem(value: 'aest', label: 'Australian Eastern Standard Time (AEST)'),
      SlimeSelectItem(value: 'nzst', label: 'New Zealand Standard Time (NZST)'),
      SlimeSelectItem(value: 'fjt', label: 'Fiji Time (FJT)'),
    ],
  ),
  SlimeSelectSeparator(),
  SlimeSelectGroup(
    label: 'South America',
    items: [
      SlimeSelectItem(value: 'art', label: 'Argentina Time (ART)'),
      SlimeSelectItem(value: 'bot', label: 'Bolivia Time (BOT)'),
      SlimeSelectItem(value: 'brt', label: 'Brasilia Time (BRT)'),
      SlimeSelectItem(value: 'clt', label: 'Chile Standard Time (CLT)'),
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
    final theme = SlimeTheme.of(context);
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
              SlimeSelect<String>(
                width: 200,
                placeholder: 'Select a fruit',
                items: _fruits,
                value: _fruit,
                onChanged: (v) => setState(() => _fruit = v),
              ),
              DemoCaption(_fruit == null ? 'Nothing picked yet' : 'Picked: $_fruit'),
            ],
          ),
        ),
        DemoSection(
          title: 'Scrollable, with groups',
          description: 'A long list scrolls inside the panel and opens scrolled to the current choice.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SlimeSelect<String>(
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
            child: SlimeSelect<String>(
              width: 200,
              items: const [
                SlimeSelectItem(value: 'light', label: 'Light', leading: SlimeIcon(SlimeIcons.sun)),
                SlimeSelectItem(value: 'dark', label: 'Dark', leading: SlimeIcon(SlimeIcons.moon)),
                SlimeSelectItem(value: 'system', label: 'System', leading: SlimeIcon(SlimeIcons.settings)),
              ],
              value: _theme,
              onChanged: (v) => setState(() => _theme = v),
            ),
          ),
        ),
        DemoSection(
          title: 'States',
          description: 'Disabled options, a disabled select, and a validation error.',
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              SlimeSelect<String>(
                width: 200,
                placeholder: 'In season only',
                items: const [
                  SlimeSelectItem(value: 'cherries', label: 'Cherries'),
                  SlimeSelectItem(value: 'mango', label: 'Mango (out of season)', enabled: false),
                  SlimeSelectItem(value: 'peaches', label: 'Peaches'),
                  SlimeSelectItem(value: 'plums', label: 'Plums (sold out)', enabled: false),
                  SlimeSelectItem(value: 'strawberries', label: 'Strawberries'),
                ],
                value: _seasonal,
                onChanged: (v) => setState(() => _seasonal = v),
              ),
              const SlimeSelect<String>(width: 160, enabled: false, placeholder: 'Disabled', items: _fruits),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SlimeSelect<String>(
                        width: 180,
                        invalid: invalid,
                        placeholder: 'Pick a size',
                        items: const [
                          SlimeSelectItem(value: 's', label: 'Small'),
                          SlimeSelectItem(value: 'm', label: 'Medium'),
                          SlimeSelectItem(value: 'l', label: 'Large'),
                        ],
                        value: _required,
                        onChanged: (v) => setState(() => _required = v),
                      ),
                      const SizedBox(width: 10),
                      SlimeButton(
                        size: SlimeButtonSize.sm,
                        variant: SlimeButtonVariant.secondary,
                        onPressed: () => setState(() => _submitted = true),
                        child: const Text('Submit'),
                      ),
                    ],
                  ),
                  if (invalid) ...[
                    const SizedBox(height: 6),
                    Text('Please pick a size.', style: theme.typography.small.copyWith(color: theme.destructive.deep)),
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
                  child: SlimeSelect<String>(
                    width: null,
                    items: const [
                      SlimeSelectItem(value: 'all', label: 'All new messages'),
                      SlimeSelectItem(value: 'mentions', label: 'Direct messages and mentions'),
                      SlimeSelectItem(value: 'none', label: 'Nothing'),
                    ],
                    value: _notify,
                    onChanged: (v) => setState(() => _notify = v),
                  ),
                ),
                const SizedBox(height: 12),
                _FormRow(
                  label: 'Email digest',
                  child: SlimeSelect<String>(
                    width: null,
                    items: const [
                      SlimeSelectItem(value: 'daily', label: 'Every day'),
                      SlimeSelectItem(value: 'weekly', label: 'Every week'),
                      SlimeSelectItem(value: 'monthly', label: 'Every month'),
                      SlimeSelectSeparator(),
                      SlimeSelectItem(value: 'never', label: 'Never'),
                    ],
                    value: _digest,
                    onChanged: (v) => setState(() => _digest = v),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    SlimeButton(
                      onPressed: () => setState(() => _saved = '$_notify / $_digest'),
                      child: const Text('Save preferences'),
                    ),
                    const SizedBox(width: 14),
                    if (_saved != null) Flexible(child: DemoCaption('Saved: $_saved')),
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
        SizedBox(width: 140, child: SlimeLabel(label)),
        Expanded(child: child),
      ],
    );
  }
}
