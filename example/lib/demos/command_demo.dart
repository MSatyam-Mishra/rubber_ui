import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo commandDemo = Demo(
  name: 'Command',
  group: 'Navigation',
  description:
      'A fast, composable command menu: a search field over a filtered list of grouped commands. One goo '
      'blob slides between the matches as you type and arrow through them, and squishes when a command runs. '
      'It also comes as a modal palette that drops in like a rubber ball.',
  builder: _build,
);

Widget _build(BuildContext context) => const _CommandDemo();

class _CommandDemo extends StatefulWidget {
  const _CommandDemo();

  @override
  State<_CommandDemo> createState() => _CommandDemoState();
}

class _CommandDemoState extends State<_CommandDemo> {
  String? _lastInline;
  String? _lastDialog;

  List<SlimeCommandEntry> _commands(void Function(String) ran) => [
    SlimeCommandGroup(
      heading: 'Suggestions',
      items: [
        SlimeCommandItem(
          label: 'Calendar',
          icon: const SlimeIcon(SlimeIcons.calendar),
          keywords: const ['date', 'schedule'],
          onSelected: () => ran('Calendar'),
        ),
        SlimeCommandItem(
          label: 'Search Emoji',
          icon: const SlimeIcon(SlimeIcons.smile),
          keywords: const ['smiley', 'face'],
          onSelected: () => ran('Search Emoji'),
        ),
        SlimeCommandItem(
          label: 'Calculator',
          icon: const SlimeIcon(SlimeIcons.chart),
          enabled: false,
          onSelected: () => ran('Calculator'),
        ),
      ],
    ),
    const SlimeCommandSeparator(),
    SlimeCommandGroup(
      heading: 'Settings',
      items: [
        SlimeCommandItem(
          label: 'Profile',
          icon: const SlimeIcon(SlimeIcons.user),
          shortcut: SlimeKbdGroup.keys(const ['Ctrl', 'P'], separator: null),
          keywords: const ['account', 'me'],
          onSelected: () => ran('Profile'),
        ),
        SlimeCommandItem(
          label: 'Billing',
          icon: const SlimeIcon(SlimeIcons.creditCard),
          shortcut: SlimeKbdGroup.keys(const ['Ctrl', 'B'], separator: null),
          keywords: const ['payment', 'invoice'],
          onSelected: () => ran('Billing'),
        ),
        SlimeCommandItem(
          label: 'Settings',
          icon: const SlimeIcon(SlimeIcons.settings),
          shortcut: SlimeKbdGroup.keys(const ['Ctrl', 'S'], separator: null),
          keywords: const ['preferences'],
          onSelected: () => ran('Settings'),
        ),
      ],
    ),
  ];

  List<SlimeCommandEntry> _paletteCommands() => [
    ..._commands((name) => setState(() => _lastDialog = name)),
    const SlimeCommandSeparator(),
    SlimeCommandGroup(
      heading: 'Navigation',
      items: [
        for (final (label, icon) in const [
          ('Home', SlimeIcons.home),
          ('Inbox', SlimeIcons.inbox),
          ('Documents', SlimeIcons.folder),
          ('Notifications', SlimeIcons.bell),
          ('Favorites', SlimeIcons.star),
          ('Messages', SlimeIcons.mail),
        ])
          SlimeCommandItem(
            label: 'Go to $label',
            icon: SlimeIcon(icon),
            onSelected: () => setState(() => _lastDialog = 'Go to $label'),
          ),
      ],
    ),
    SlimeCommandGroup(
      heading: 'Actions',
      items: [
        SlimeCommandItem(
          label: 'Copy link',
          icon: const SlimeIcon(SlimeIcons.link),
          onSelected: () => setState(() => _lastDialog = 'Copy link'),
        ),
        SlimeCommandItem(
          label: 'Download report',
          icon: const SlimeIcon(SlimeIcons.download),
          onSelected: () => setState(() => _lastDialog = 'Download report'),
        ),
        SlimeCommandItem(
          label: 'Log out',
          icon: const SlimeIcon(SlimeIcons.logOut),
          keywords: const ['sign out', 'exit'],
          onSelected: () => setState(() => _lastDialog = 'Log out'),
        ),
      ],
    ),
  ];

  void _openPalette() {
    showSlimeCommandDialog(context: context, children: _paletteCommands());
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): _openPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _openPalette,
      },
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DemoSection(
              title: 'Inline',
              description:
                  'Type to filter (keywords match too, and loose letters like "clnd" still find Calendar). '
                  'Use the arrow keys and Enter, or click.',
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 450),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SlimeCommand(maxHeight: 320, children: _commands((name) => setState(() => _lastInline = name))),
                      const SizedBox(height: 10),
                      DemoCaption(_lastInline == null ? 'Run a command...' : 'Ran: $_lastInline'),
                    ],
                  ),
                ),
              ),
            ),
            DemoSection(
              title: 'Dialog',
              description:
                  'Opens a modal palette. Escape or a click outside closes it; picking a command closes it '
                  'and then runs the command.',
              child: Wrap(
                spacing: 14,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SlimeButton(
                    variant: SlimeButtonVariant.outline,
                    leading: const SlimeIcon(SlimeIcons.command),
                    onPressed: _openPalette,
                    child: const Text('Open command palette'),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const DemoCaption('or press'),
                      const SizedBox(width: 8),
                      SlimeKbdGroup.keys(const ['Ctrl', 'K']),
                    ],
                  ),
                  if (_lastDialog != null) DemoCaption('Ran: $_lastDialog'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
