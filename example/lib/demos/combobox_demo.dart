import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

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
  SlimeComboboxItem(value: 'next', label: 'Next.js', keywords: ['react', 'vercel']),
  SlimeComboboxItem(value: 'sveltekit', label: 'SvelteKit', keywords: ['svelte']),
  SlimeComboboxItem(value: 'nuxt', label: 'Nuxt.js', keywords: ['vue']),
  SlimeComboboxItem(value: 'remix', label: 'Remix', keywords: ['react']),
  SlimeComboboxItem(value: 'astro', label: 'Astro', keywords: ['islands']),
];

const _statuses = [
  SlimeComboboxItem(value: 'backlog', label: 'Backlog', icon: SlimeIcon(SlimeIcons.info)),
  SlimeComboboxItem(value: 'todo', label: 'Todo', icon: SlimeIcon(SlimeIcons.circle)),
  SlimeComboboxItem(value: 'in-progress', label: 'In Progress', icon: SlimeIcon(SlimeIcons.loader)),
  SlimeComboboxItem(value: 'done', label: 'Done', icon: SlimeIcon(SlimeIcons.circleCheck)),
  SlimeComboboxItem(value: 'canceled', label: 'Canceled', icon: SlimeIcon(SlimeIcons.close)),
];

const _languages = [
  SlimeComboboxItem(value: 'dart', label: 'Dart'),
  SlimeComboboxItem(value: 'kotlin', label: 'Kotlin'),
  SlimeComboboxItem(value: 'swift', label: 'Swift'),
  SlimeComboboxItem(value: 'typescript', label: 'TypeScript', keywords: ['javascript', 'ts']),
  SlimeComboboxItem(value: 'rust', label: 'Rust'),
  SlimeComboboxItem(value: 'go', label: 'Go', keywords: ['golang']),
  SlimeComboboxItem(value: 'python', label: 'Python'),
  SlimeComboboxItem(value: 'cobol', label: 'COBOL (retired)', enabled: false),
  SlimeComboboxItem(value: 'elixir', label: 'Elixir'),
  SlimeComboboxItem(value: 'zig', label: 'Zig'),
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
    final theme = SlimeTheme.of(context);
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
              SlimeCombobox<String>(
                width: 220,
                items: _frameworks,
                value: _framework,
                placeholder: 'Select framework...',
                searchPlaceholder: 'Search framework...',
                emptyText: 'No framework found.',
                onChanged: (v) => setState(() => _framework = v),
              ),
              DemoCaption(_framework == null ? 'No framework' : 'Value: $_framework'),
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
              SlimeCombobox<String>(
                width: 160,
                panelWidth: 210,
                side: SlimeSide.right,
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
            child: SlimeCombobox<String>.multiple(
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
              SlimeCombobox<String>(
                width: 200,
                invalid: _owner == null,
                items: const [
                  SlimeComboboxItem(value: 'ada', label: 'Ada Lovelace'),
                  SlimeComboboxItem(value: 'grace', label: 'Grace Hopper'),
                  SlimeComboboxItem(value: 'alan', label: 'Alan Turing'),
                ],
                value: _owner,
                placeholder: 'Assign an owner',
                onChanged: (v) => setState(() => _owner = v),
              ),
              const SlimeCombobox<String>(width: 180, enabled: false, items: _frameworks, placeholder: 'Disabled'),
            ],
          ),
        ),
      ],
    );
  }
}
