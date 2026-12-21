import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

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

  List<RubberCommandEntry> _commands(void Function(String) ran) => [
    RubberCommandGroup(
      heading: 'Suggestions',
      items: [
        RubberCommandItem(
          label: 'Calendar',
          icon: const RubberIcon(RubberIcons.calendar),
          keywords: const ['date', 'schedule'],
          onSelected: () => ran('Calendar'),
        ),
        RubberCommandItem(
          label: 'Search Emoji',
          icon: const RubberIcon(RubberIcons.smile),
          keywords: const ['smiley', 'face'],
          onSelected: () => ran('Search Emoji'),
        ),
        RubberCommandItem(
          label: 'Calculator',
          icon: const RubberIcon(RubberIcons.chart),
          enabled: false,
          onSelected: () => ran('Calculator'),
        ),
      ],
    ),
    const RubberCommandSeparator(),
    RubberCommandGroup(
      heading: 'Settings',
      items: [
        RubberCommandItem(
          label: 'Profile',
          icon: const RubberIcon(RubberIcons.user),
          shortcut: RubberKbdGroup.keys(const ['Ctrl', 'P'], separator: null),
          keywords: const ['account', 'me'],
          onSelected: () => ran('Profile'),
        ),
        RubberCommandItem(
          label: 'Billing',
          icon: const RubberIcon(RubberIcons.creditCard),
          shortcut: RubberKbdGroup.keys(const ['Ctrl', 'B'], separator: null),
          keywords: const ['payment', 'invoice'],
          onSelected: () => ran('Billing'),
        ),
        RubberCommandItem(
          label: 'Settings',
          icon: const RubberIcon(RubberIcons.settings),
          shortcut: RubberKbdGroup.keys(const ['Ctrl', 'S'], separator: null),
          keywords: const ['preferences'],
          onSelected: () => ran('Settings'),
        ),
      ],
    ),
  ];

  List<RubberCommandEntry> _paletteCommands() => [
    ..._commands((name) => setState(() => _lastDialog = name)),
    const RubberCommandSeparator(),
    RubberCommandGroup(
      heading: 'Navigation',
      items: [
        for (final (label, icon) in const [
          ('Home', RubberIcons.home),
          ('Inbox', RubberIcons.inbox),
          ('Documents', RubberIcons.folder),
          ('Notifications', RubberIcons.bell),
          ('Favorites', RubberIcons.star),
          ('Messages', RubberIcons.mail),
        ])
          RubberCommandItem(
            label: 'Go to $label',
            icon: RubberIcon(icon),
            onSelected: () => setState(() => _lastDialog = 'Go to $label'),
          ),
      ],
    ),
    RubberCommandGroup(
      heading: 'Actions',
      items: [
        RubberCommandItem(
          label: 'Copy link',
          icon: const RubberIcon(RubberIcons.link),
          onSelected: () => setState(() => _lastDialog = 'Copy link'),
        ),
        RubberCommandItem(
          label: 'Download report',
          icon: const RubberIcon(RubberIcons.download),
          onSelected: () => setState(() => _lastDialog = 'Download report'),
        ),
        RubberCommandItem(
          label: 'Log out',
          icon: const RubberIcon(RubberIcons.logOut),
          keywords: const ['sign out', 'exit'],
          onSelected: () => setState(() => _lastDialog = 'Log out'),
        ),
      ],
    ),
  ];

  void _openPalette() {
    showRubberCommandDialog(context: context, children: _paletteCommands());
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openPalette,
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
                      RubberCommand(
                        maxHeight: 320,
                        children: _commands(
                          (name) => setState(() => _lastInline = name),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DemoCaption(
                        _lastInline == null
                            ? 'Run a command...'
                            : 'Ran: $_lastInline',
                      ),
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
                  RubberButton(
                    variant: RubberButtonVariant.outline,
                    leading: const RubberIcon(RubberIcons.command),
                    onPressed: _openPalette,
                    child: const Text('Open command palette'),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const DemoCaption('or press'),
                      const SizedBox(width: 8),
                      RubberKbdGroup.keys(const ['Ctrl', 'K']),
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
