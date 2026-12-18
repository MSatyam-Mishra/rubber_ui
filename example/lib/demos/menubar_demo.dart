import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo menubarDemo = Demo(
  name: 'Menubar',
  group: 'Navigation',
  description: 'A visually persistent menu common in desktop applications. One rubber blob marks the open menu and '
      'slides like goo between triggers: once a menu is open, hover the others or use ArrowLeft / ArrowRight.',
  builder: _build,
);

Widget _build(BuildContext context) => const _MenubarDemo();

class _MenubarDemo extends StatefulWidget {
  const _MenubarDemo();

  @override
  State<_MenubarDemo> createState() => _MenubarDemoState();
}

class _MenubarDemoState extends State<_MenubarDemo> {
  bool _bookmarks = false;
  bool _fullUrls = true;
  String _profile = 'benoit';
  String _last = 'nothing yet';
  bool _grid = true;
  bool _snap = false;
  String _zoom = '100%';
  String _editor = 'nothing yet';

  void _pick(String what) => setState(() => _last = what);

  SlimeMenuItem _item(String label, {String? shortcut, bool enabled = true, bool inset = false}) => SlimeMenuItem(
        shortcut: shortcut,
        enabled: enabled,
        inset: inset,
        onSelected: () => _pick(label),
        child: Text(label),
      );

  SlimeMenuItem _tool(String label, SlimeIcons icon, {String? keys, bool destructive = false}) => SlimeMenuItem(
        leading: SlimeIcon(icon),
        shortcut: keys,
        destructive: destructive,
        onSelected: () => setState(() => _editor = label),
        child: Text(label),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Browser menubar',
          description: 'Shortcuts, submenus, checkbox and radio items, disabled entries.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeMenubar(
                semanticLabel: 'Browser menu',
                children: [
                  SlimeMenubarMenu(label: const Text('File'), children: [
                    _item('New Tab', shortcut: '⌘T'),
                    _item('New Window', shortcut: '⌘N'),
                    _item('New Incognito Window', enabled: false),
                    const SlimeMenuSeparator(),
                    SlimeSubmenu(label: const Text('Share'), children: [
                      _item('Email link'),
                      _item('Messages'),
                      _item('Notes'),
                    ]),
                    const SlimeMenuSeparator(),
                    _item('Print...', shortcut: '⌘P'),
                  ]),
                  SlimeMenubarMenu(label: const Text('Edit'), children: [
                    _item('Undo', shortcut: '⌘Z'),
                    _item('Redo', shortcut: '⇧⌘Z'),
                    const SlimeMenuSeparator(),
                    SlimeSubmenu(label: const Text('Find'), children: [
                      _item('Search the web'),
                      const SlimeMenuSeparator(),
                      _item('Find...'),
                      _item('Find Next'),
                      _item('Find Previous'),
                    ]),
                    const SlimeMenuSeparator(),
                    _item('Cut'),
                    _item('Copy'),
                    _item('Paste'),
                  ]),
                  SlimeMenubarMenu(label: const Text('View'), children: [
                    SlimeMenuCheckboxItem(
                      value: _bookmarks,
                      onChanged: (v) => setState(() => _bookmarks = v),
                      child: const Text('Always Show Bookmarks Bar'),
                    ),
                    SlimeMenuCheckboxItem(
                      value: _fullUrls,
                      onChanged: (v) => setState(() => _fullUrls = v),
                      child: const Text('Always Show Full URLs'),
                    ),
                    const SlimeMenuSeparator(),
                    _item('Reload', shortcut: '⌘R', inset: true),
                    _item('Force Reload', shortcut: '⇧⌘R', enabled: false, inset: true),
                    const SlimeMenuSeparator(),
                    _item('Toggle Fullscreen', inset: true),
                    const SlimeMenuSeparator(),
                    _item('Hide Sidebar', inset: true),
                  ]),
                  SlimeMenubarMenu(label: const Text('Profiles'), children: [
                    SlimeMenuRadioGroup<String>(
                      value: _profile,
                      onChanged: (v) => setState(() => _profile = v),
                      children: const [
                        SlimeMenuRadioItem(value: 'andy', child: Text('Andy')),
                        SlimeMenuRadioItem(value: 'benoit', child: Text('Benoit')),
                        SlimeMenuRadioItem(value: 'luis', child: Text('Luis')),
                      ],
                    ),
                    const SlimeMenuSeparator(),
                    _item('Edit...', inset: true),
                    const SlimeMenuSeparator(),
                    _item('Add Profile...', inset: true),
                  ]),
                ],
              ),
              const SizedBox(height: 14),
              DemoCaption('Last action: $_last. Bookmarks bar ${_bookmarks ? 'on' : 'off'}, full URLs '
                  '${_fullUrls ? 'on' : 'off'}, profile: $_profile.'),
            ],
          ),
        ),
        DemoSection(
          title: 'Editor menubar',
          description: 'Icons, rubber keycap shortcuts and a destructive item. Tab to the bar, then use the arrow '
              'keys: the bar is a single tab stop.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeMenubar(
                semanticLabel: 'Editor menu',
                children: [
                  SlimeMenubarMenu(
                    label: const Text('Shape'),
                    shortcutStyle: SlimeMenuShortcutStyle.keycaps,
                    children: [
                      _tool('Circle', SlimeIcons.circle, keys: 'O'),
                      _tool('Star', SlimeIcons.star, keys: 'S'),
                      _tool('Heart', SlimeIcons.heart, keys: 'H'),
                      const SlimeMenuSeparator(),
                      _tool('Duplicate', SlimeIcons.copy, keys: 'Ctrl+D'),
                      _tool('Delete shape', SlimeIcons.trash, keys: 'Del', destructive: true),
                    ],
                  ),
                  SlimeMenubarMenu(
                    label: const Text('Arrange'),
                    shortcutStyle: SlimeMenuShortcutStyle.keycaps,
                    children: [
                      _tool('Align left', SlimeIcons.alignLeft, keys: 'Alt+A'),
                      _tool('Align center', SlimeIcons.alignCenter, keys: 'Alt+H'),
                      _tool('Align right', SlimeIcons.alignRight, keys: 'Alt+D'),
                      const SlimeMenuSeparator(),
                      SlimeMenuCheckboxItem(
                        value: _grid,
                        onChanged: (v) => setState(() => _grid = v),
                        child: const Text('Show grid'),
                      ),
                      SlimeMenuCheckboxItem(
                        value: _snap,
                        onChanged: (v) => setState(() => _snap = v),
                        child: const Text('Snap to grid'),
                      ),
                    ],
                  ),
                  SlimeMenubarMenu(
                    label: const Text('Zoom'),
                    children: [
                      SlimeMenuRadioGroup<String>(
                        value: _zoom,
                        onChanged: (v) => setState(() => _zoom = v),
                        children: [
                          for (final z in ['50%', '100%', '200%']) SlimeMenuRadioItem(value: z, child: Text(z)),
                        ],
                      ),
                    ],
                  ),
                  const SlimeMenubarMenu(enabled: false, label: Text('Plugins'), children: []),
                ],
              ),
              const SizedBox(height: 14),
              DemoCaption('Last tool: $_editor. Grid ${_grid ? 'shown' : 'hidden'}, snap ${_snap ? 'on' : 'off'}, '
                  'zoom $_zoom.'),
            ],
          ),
        ),
      ],
    );
  }
}
