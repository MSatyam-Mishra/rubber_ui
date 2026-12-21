import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo comboboxDemo = Demo(
  name: 'Combobox',
  group: 'Forms',
  description:
      'An autocomplete picker: a rubber trigger pops open a panel with a search field and a filtered list. '
      'The highlight blob slides like goo as you type and arrow through the matches, and picked values in the '
      'multiple mode pop into the trigger as squishy chips.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ComboboxDemo();

const _frameworks = [
  RubberComboboxItem(
    value: 'next',
    label: 'Next.js',
    keywords: ['react', 'vercel'],
  ),
  RubberComboboxItem(
    value: 'sveltekit',
    label: 'SvelteKit',
    keywords: ['svelte'],
  ),
  RubberComboboxItem(value: 'nuxt', label: 'Nuxt.js', keywords: ['vue']),
  RubberComboboxItem(value: 'remix', label: 'Remix', keywords: ['react']),
  RubberComboboxItem(value: 'astro', label: 'Astro', keywords: ['islands']),
];

const _statuses = [
  RubberComboboxItem(
    value: 'backlog',
    label: 'Backlog',
    icon: RubberIcon(RubberIcons.info),
  ),
  RubberComboboxItem(
    value: 'todo',
    label: 'Todo',
    icon: RubberIcon(RubberIcons.circle),
  ),
  RubberComboboxItem(
    value: 'in-progress',
    label: 'In Progress',
    icon: RubberIcon(RubberIcons.loader),
  ),
  RubberComboboxItem(
    value: 'done',
    label: 'Done',
    icon: RubberIcon(RubberIcons.circleCheck),
  ),
  RubberComboboxItem(
    value: 'canceled',
    label: 'Canceled',
    icon: RubberIcon(RubberIcons.close),
  ),
];

const _languages = [
  RubberComboboxItem(value: 'dart', label: 'Dart'),
  RubberComboboxItem(value: 'kotlin', label: 'Kotlin'),
  RubberComboboxItem(value: 'swift', label: 'Swift'),
  RubberComboboxItem(
    value: 'typescript',
    label: 'TypeScript',
    keywords: ['javascript', 'ts'],
  ),
  RubberComboboxItem(value: 'rust', label: 'Rust'),
  RubberComboboxItem(value: 'go', label: 'Go', keywords: ['golang']),
  RubberComboboxItem(value: 'python', label: 'Python'),
  RubberComboboxItem(value: 'cobol', label: 'COBOL (retired)', enabled: false),
  RubberComboboxItem(value: 'elixir', label: 'Elixir'),
  RubberComboboxItem(value: 'zig', label: 'Zig'),
];

class _ComboboxDemo extends StatefulWidget {
  const _ComboboxDemo();

  @override
  State<_ComboboxDemo> createState() => _ComboboxDemoState();
}

class _ComboboxDemoState extends State<_ComboboxDemo> {
  String? _framework;
  String? _status;
  List<String> _picked = const ['dart', 'rust'];
  String? _owner;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Framework picker',
          description:
              'Type to filter (keywords like "vue" match too), use the arrows and Enter. '
              'Picking the selected framework again clears it.',
          child: Wrap(
            spacing: 16,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RubberCombobox<String>(
                width: 220,
                items: _frameworks,
                value: _framework,
                placeholder: 'Select framework...',
                searchPlaceholder: 'Search framework...',
                emptyText: 'No framework found.',
                onChanged: (v) => setState(() => _framework = v),
              ),
              DemoCaption(
                _framework == null ? 'No framework' : 'Value: $_framework',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Status picker',
          description: 'Options with icons, opening to the side.',
          child: Row(
            children: [
              Text('Status', style: theme.typography.muted),
              const SizedBox(width: 14),
              RubberCombobox<String>(
                width: 160,
                panelWidth: 210,
                side: RubberSide.right,
                items: _statuses,
                value: _status,
                placeholder: '+ Set status',
                searchPlaceholder: 'Change status...',
                emptyText: 'No status found.',
                onChanged: (v) => setState(() => _status = v),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Multiple',
          description:
              'The panel stays open while you pick; each pick pops a chip into the trigger. '
              'Press the x on a chip to remove it.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberCombobox<String>.multiple(
              width: 340,
              items: _languages,
              values: _picked,
              placeholder: 'Pick languages...',
              searchPlaceholder: 'Search languages...',
              heading: 'Languages',
              onValuesChanged: (v) => setState(() => _picked = v),
            ),
          ),
        ),
        DemoSection(
          title: 'States',
          description: 'A validation error until something is picked, and a disabled combobox.',
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RubberCombobox<String>(
                width: 200,
                invalid: _owner == null,
                items: const [
                  RubberComboboxItem(value: 'ada', label: 'Ada Lovelace'),
                  RubberComboboxItem(value: 'grace', label: 'Grace Hopper'),
                  RubberComboboxItem(value: 'alan', label: 'Alan Turing'),
                ],
                value: _owner,
                placeholder: 'Assign an owner',
                onChanged: (v) => setState(() => _owner = v),
              ),
              const RubberCombobox<String>(
                width: 180,
                enabled: false,
                items: _frameworks,
                placeholder: 'Disabled',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
