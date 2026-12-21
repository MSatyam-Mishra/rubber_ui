import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo dropdownMenuDemo = Demo(
  name: 'Dropdown Menu',
  group: 'Navigation',
  description:
      'Displays a menu of actions or options, triggered by a button. The rubber panel pops out of its '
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

  RubberMenuItem _item(
    String label,
    RubberIcons icon, {
    String? shortcut,
    bool enabled = true,
  }) => RubberMenuItem(
    leading: RubberIcon(icon),
    shortcut: shortcut,
    enabled: enabled,
    onSelected: () => _pick(label),
    child: Text(label),
  );

  Widget _trigger(MenuController controller, String label) => RubberButton(
    variant: RubberButtonVariant.outline,
    trailing: const RubberIcon(RubberIcons.chevronDown),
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
          description:
              'Labels, groups, shortcuts, a submenu and a disabled item. Try ArrowDown on the focused '
              'button, the arrow keys, typing a letter, Enter and Escape.',
          child: DemoWrap(
            children: [
              RubberDropdownMenu(
                width: 230,
                builder: (context, controller) => RubberButton(
                  variant: RubberButtonVariant.outline,
                  onPressed: controller.toggle,
                  child: const Text('Open'),
                ),
                children: [
                  const RubberMenuLabel(child: Text('My Account')),
                  RubberMenuGroup(
                    children: [
                      _item('Profile', RubberIcons.user, shortcut: '⇧⌘P'),
                      _item('Billing', RubberIcons.creditCard, shortcut: '⌘B'),
                      _item('Settings', RubberIcons.settings, shortcut: '⌘S'),
                      _item(
                        'Keyboard shortcuts',
                        RubberIcons.keyboard,
                        shortcut: '⌘K',
                      ),
                    ],
                  ),
                  const RubberMenuSeparator(),
                  RubberMenuGroup(
                    children: [
                      _item('Team', RubberIcons.layers),
                      RubberSubmenu(
                        leading: const RubberIcon(RubberIcons.plus),
                        label: const Text('Invite users'),
                        children: [
                          _item('Email', RubberIcons.mail),
                          _item('Message', RubberIcons.inbox),
                          const RubberMenuSeparator(),
                          _item('More...', RubberIcons.moreHorizontal),
                        ],
                      ),
                      _item('New Team', RubberIcons.plus, shortcut: '⌘+T'),
                    ],
                  ),
                  const RubberMenuSeparator(),
                  _item('GitHub', RubberIcons.link),
                  _item('Support', RubberIcons.info),
                  _item('API', RubberIcons.terminal, enabled: false),
                  const RubberMenuSeparator(),
                  _item('Log out', RubberIcons.logOut, shortcut: '⇧⌘Q'),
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
              RubberDropdownMenu(
                width: 220,
                builder: (context, controller) =>
                    _trigger(controller, 'Appearance'),
                children: [
                  const RubberMenuLabel(child: Text('Appearance')),
                  const RubberMenuSeparator(),
                  RubberMenuCheckboxItem(
                    value: _statusBar,
                    onChanged: (v) => setState(() => _statusBar = v),
                    child: const Text('Status Bar'),
                  ),
                  const RubberMenuCheckboxItem(
                    value: false,
                    onChanged: null,
                    child: Text('Activity Bar'),
                  ),
                  RubberMenuCheckboxItem(
                    value: _panel,
                    onChanged: (v) => setState(() => _panel = v),
                    child: const Text('Panel'),
                  ),
                ],
              ),
              DemoCaption(
                'Status bar ${_statusBar ? 'on' : 'off'}, panel ${_panel ? 'on' : 'off'}.',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Radio group',
          description: 'One choice out of several: a glossy bead drops into the selected item.',
          child: DemoWrap(
            children: [
              RubberDropdownMenu(
                width: 220,
                builder: (context, controller) =>
                    _trigger(controller, 'Panel position'),
                children: [
                  const RubberMenuLabel(child: Text('Panel Position')),
                  const RubberMenuSeparator(),
                  RubberMenuRadioGroup<String>(
                    value: _position,
                    onChanged: (v) => setState(() => _position = v),
                    children: const [
                      RubberMenuRadioItem(value: 'top', child: Text('Top')),
                      RubberMenuRadioItem(
                        value: 'bottom',
                        child: Text('Bottom'),
                      ),
                      RubberMenuRadioItem(value: 'right', child: Text('Right')),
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
              RubberDropdownMenu(
                align: RubberAlign.end,
                shortcutStyle: RubberMenuShortcutStyle.keycaps,
                builder: (context, controller) => RubberButton.icon(
                  icon: const RubberIcon(RubberIcons.moreHorizontal),
                  semanticLabel: 'File actions',
                  onPressed: controller.toggle,
                ),
                children: [
                  for (final (label, icon, keys) in [
                    ('Edit', RubberIcons.pencil, 'Ctrl+E'),
                    ('Duplicate', RubberIcons.copy, 'Ctrl+D'),
                    ('Download', RubberIcons.download, 'Ctrl+S'),
                  ])
                    RubberMenuItem(
                      leading: RubberIcon(icon),
                      shortcut: keys,
                      onSelected: () =>
                          setState(() => _file = 'Selected: $label'),
                      child: Text(label),
                    ),
                  RubberSubmenu(
                    leading: const RubberIcon(RubberIcons.share),
                    label: const Text('Share'),
                    children: [
                      for (final target in ['Email link', 'Messages', 'Notes'])
                        RubberMenuItem(
                          onSelected: () =>
                              setState(() => _file = 'Shared via $target'),
                          child: Text(target),
                        ),
                    ],
                  ),
                  const RubberMenuSeparator(),
                  RubberMenuItem(
                    leading: const RubberIcon(RubberIcons.trash),
                    shortcut: 'Ctrl+Del',
                    destructive: true,
                    onSelected: () =>
                        setState(() => _file = 'Deleted (not really)'),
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
