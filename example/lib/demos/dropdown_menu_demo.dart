import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo dropdownMenuDemo = Demo(
  name: 'Dropdown Menu',
  group: 'Navigation',
  description: 'Displays a menu of actions or options, triggered by a button. The rubber panel pops out of its '
      'trigger, a goo blob slides after the hovered or keyboard-highlighted item, and submenus pop out to the side.',
  builder: _build,
);

Widget _build(BuildContext context) => const _DropdownMenuDemo();

class _DropdownMenuDemo extends StatefulWidget {
  const _DropdownMenuDemo();

  @override
  State<_DropdownMenuDemo> createState() => _DropdownMenuDemoState();
}

class _DropdownMenuDemoState extends State<_DropdownMenuDemo> {
  String _last = 'nothing yet';
  bool _statusBar = true;
  bool _panel = false;
  String _position = 'bottom';
  String _file = 'Selected: nothing yet';

  void _pick(String what) => setState(() => _last = what);

  SlimeMenuItem _item(String label, SlimeIcons icon, {String? shortcut, bool enabled = true}) => SlimeMenuItem(
        leading: SlimeIcon(icon),
        shortcut: shortcut,
        enabled: enabled,
        onSelected: () => _pick(label),
        child: Text(label),
      );

  Widget _trigger(MenuController controller, String label) => SlimeButton(
        variant: SlimeButtonVariant.outline,
        trailing: const SlimeIcon(SlimeIcons.chevronDown),
        onPressed: controller.toggle,
        child: Text(label),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Account menu',
          description: 'Labels, groups, shortcuts, a submenu and a disabled item. Try ArrowDown on the focused '
              'button, the arrow keys, typing a letter, Enter and Escape.',
          child: DemoWrap(
            children: [
              SlimeDropdownMenu(
                width: 230,
                builder: (context, controller) => SlimeButton(
                  variant: SlimeButtonVariant.outline,
                  onPressed: controller.toggle,
                  child: const Text('Open'),
                ),
                children: [
                  const SlimeMenuLabel(child: Text('My Account')),
                  SlimeMenuGroup(children: [
                    _item('Profile', SlimeIcons.user, shortcut: '⇧⌘P'),
                    _item('Billing', SlimeIcons.creditCard, shortcut: '⌘B'),
                    _item('Settings', SlimeIcons.settings, shortcut: '⌘S'),
                    _item('Keyboard shortcuts', SlimeIcons.keyboard, shortcut: '⌘K'),
                  ]),
                  const SlimeMenuSeparator(),
                  SlimeMenuGroup(children: [
                    _item('Team', SlimeIcons.layers),
                    SlimeSubmenu(
                      leading: const SlimeIcon(SlimeIcons.plus),
                      label: const Text('Invite users'),
                      children: [
                        _item('Email', SlimeIcons.mail),
                        _item('Message', SlimeIcons.inbox),
                        const SlimeMenuSeparator(),
                        _item('More...', SlimeIcons.moreHorizontal),
                      ],
                    ),
                    _item('New Team', SlimeIcons.plus, shortcut: '⌘+T'),
                  ]),
                  const SlimeMenuSeparator(),
                  _item('GitHub', SlimeIcons.link),
                  _item('Support', SlimeIcons.info),
                  _item('API', SlimeIcons.terminal, enabled: false),
                  const SlimeMenuSeparator(),
                  _item('Log out', SlimeIcons.logOut, shortcut: '⇧⌘Q'),
                ],
              ),
              DemoCaption('Last selected: $_last'),
            ],
          ),
        ),
        DemoSection(
          title: 'Checkboxes',
          description: 'Checkbox items stay open while you toggle them; the check mark pops in with a wobble.',
          child: DemoWrap(
            children: [
              SlimeDropdownMenu(
                width: 220,
                builder: (context, controller) => _trigger(controller, 'Appearance'),
                children: [
                  const SlimeMenuLabel(child: Text('Appearance')),
                  const SlimeMenuSeparator(),
                  SlimeMenuCheckboxItem(
                    value: _statusBar,
                    onChanged: (v) => setState(() => _statusBar = v),
                    child: const Text('Status Bar'),
                  ),
                  const SlimeMenuCheckboxItem(value: false, onChanged: null, child: Text('Activity Bar')),
                  SlimeMenuCheckboxItem(
                    value: _panel,
                    onChanged: (v) => setState(() => _panel = v),
                    child: const Text('Panel'),
                  ),
                ],
              ),
              DemoCaption('Status bar ${_statusBar ? 'on' : 'off'}, panel ${_panel ? 'on' : 'off'}.'),
            ],
          ),
        ),
        DemoSection(
          title: 'Radio group',
          description: 'One choice out of several: a glossy bead drops into the selected item.',
          child: DemoWrap(
            children: [
              SlimeDropdownMenu(
                width: 220,
                builder: (context, controller) => _trigger(controller, 'Panel position'),
                children: [
                  const SlimeMenuLabel(child: Text('Panel Position')),
                  const SlimeMenuSeparator(),
                  SlimeMenuRadioGroup<String>(
                    value: _position,
                    onChanged: (v) => setState(() => _position = v),
                    children: const [
                      SlimeMenuRadioItem(value: 'top', child: Text('Top')),
                      SlimeMenuRadioItem(value: 'bottom', child: Text('Bottom')),
                      SlimeMenuRadioItem(value: 'right', child: Text('Right')),
                    ],
                  ),
                ],
              ),
              DemoCaption('Panel position: $_position'),
            ],
          ),
        ),
        DemoSection(
          title: 'Keycaps and destructive items',
          description: 'Shortcuts can be drawn as rubber keycaps. Over a destructive item the blob turns cherry.',
          child: DemoWrap(
            children: [
              SlimeDropdownMenu(
                align: SlimeAlign.end,
                shortcutStyle: SlimeMenuShortcutStyle.keycaps,
                builder: (context, controller) => SlimeButton.icon(
                  icon: const SlimeIcon(SlimeIcons.moreHorizontal),
                  semanticLabel: 'File actions',
                  onPressed: controller.toggle,
                ),
                children: [
                  for (final (label, icon, keys) in [
                    ('Edit', SlimeIcons.pencil, 'Ctrl+E'),
                    ('Duplicate', SlimeIcons.copy, 'Ctrl+D'),
                    ('Download', SlimeIcons.download, 'Ctrl+S'),
                  ])
                    SlimeMenuItem(
                      leading: SlimeIcon(icon),
                      shortcut: keys,
                      onSelected: () => setState(() => _file = 'Selected: $label'),
                      child: Text(label),
                    ),
                  SlimeSubmenu(
                    leading: const SlimeIcon(SlimeIcons.share),
                    label: const Text('Share'),
                    children: [
                      for (final target in ['Email link', 'Messages', 'Notes'])
                        SlimeMenuItem(
                          onSelected: () => setState(() => _file = 'Shared via $target'),
                          child: Text(target),
                        ),
                    ],
                  ),
                  const SlimeMenuSeparator(),
                  SlimeMenuItem(
                    leading: const SlimeIcon(SlimeIcons.trash),
                    shortcut: 'Ctrl+Del',
                    destructive: true,
                    onSelected: () => setState(() => _file = 'Deleted (not really)'),
                    child: const Text('Delete'),
                  ),
                ],
              ),
              DemoCaption(_file),
            ],
          ),
        ),
      ],
    );
  }
}
