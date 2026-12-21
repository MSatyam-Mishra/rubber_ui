import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo menubarDemo = Demo(
  name: 'Menubar',
  group: 'Navigation',
  description:
      'A visually persistent menu common in desktop applications. One rubber blob marks the open menu and '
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

  RubberMenuItem _item(
    String label, {
    String? shortcut,
    bool enabled = true,
    bool inset = false,
  }) => RubberMenuItem(
    shortcut: shortcut,
    enabled: enabled,
    inset: inset,
    onSelected: () => _pick(label),
    child: Text(label),
  );

  RubberMenuItem _tool(
    String label,
    RubberIcons icon, {
    String? keys,
    bool destructive = false,
  }) => RubberMenuItem(
    leading: RubberIcon(icon),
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
              RubberMenubar(
                semanticLabel: 'Browser menu',
                children: [
                  RubberMenubarMenu(
                    label: const Text('File'),
                    children: [
                      _item('New Tab', shortcut: '⌘T'),
                      _item('New Window', shortcut: '⌘N'),
                      _item('New Incognito Window', enabled: false),
                      const RubberMenuSeparator(),
                      RubberSubmenu(
                        label: const Text('Share'),
                        children: [
                          _item('Email link'),
                          _item('Messages'),
                          _item('Notes'),
                        ],
                      ),
                      const RubberMenuSeparator(),
                      _item('Print...', shortcut: '⌘P'),
                    ],
                  ),
                  RubberMenubarMenu(
                    label: const Text('Edit'),
                    children: [
                      _item('Undo', shortcut: '⌘Z'),
                      _item('Redo', shortcut: '⇧⌘Z'),
                      const RubberMenuSeparator(),
                      RubberSubmenu(
                        label: const Text('Find'),
                        children: [
                          _item('Search the web'),
                          const RubberMenuSeparator(),
                          _item('Find...'),
                          _item('Find Next'),
                          _item('Find Previous'),
                        ],
                      ),
                      const RubberMenuSeparator(),
                      _item('Cut'),
                      _item('Copy'),
                      _item('Paste'),
                    ],
                  ),
                  RubberMenubarMenu(
                    label: const Text('View'),
                    children: [
                      RubberMenuCheckboxItem(
                        value: _bookmarks,
                        onChanged: (v) => setState(() => _bookmarks = v),
                        child: const Text('Always Show Bookmarks Bar'),
                      ),
                      RubberMenuCheckboxItem(
                        value: _fullUrls,
                        onChanged: (v) => setState(() => _fullUrls = v),
                        child: const Text('Always Show Full URLs'),
                      ),
                      const RubberMenuSeparator(),
                      _item('Reload', shortcut: '⌘R', inset: true),
                      _item(
                        'Force Reload',
                        shortcut: '⇧⌘R',
                        enabled: false,
                        inset: true,
                      ),
                      const RubberMenuSeparator(),
                      _item('Toggle Fullscreen', inset: true),
                      const RubberMenuSeparator(),
                      _item('Hide Sidebar', inset: true),
                    ],
                  ),
                  RubberMenubarMenu(
                    label: const Text('Profiles'),
                    children: [
                      RubberMenuRadioGroup<String>(
                        value: _profile,
                        onChanged: (v) => setState(() => _profile = v),
                        children: const [
                          RubberMenuRadioItem(
                            value: 'andy',
                            child: Text('Andy'),
                          ),
                          RubberMenuRadioItem(
                            value: 'benoit',
                            child: Text('Benoit'),
                          ),
                          RubberMenuRadioItem(
                            value: 'luis',
                            child: Text('Luis'),
                          ),
                        ],
                      ),
                      const RubberMenuSeparator(),
                      _item('Edit...', inset: true),
                      const RubberMenuSeparator(),
                      _item('Add Profile...', inset: true),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DemoCaption(
                'Last action: $_last. Bookmarks bar ${_bookmarks ? 'on' : 'off'}, full URLs '
                '${_fullUrls ? 'on' : 'off'}, profile: $_profile.',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Editor menubar',
          description:
              'Icons, rubber keycap shortcuts and a destructive item. Tab to the bar, then use the arrow '
              'keys: the bar is a single tab stop.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberMenubar(
                semanticLabel: 'Editor menu',
                children: [
                  RubberMenubarMenu(
                    label: const Text('Shape'),
                    shortcutStyle: RubberMenuShortcutStyle.keycaps,
                    children: [
                      _tool('Circle', RubberIcons.circle, keys: 'O'),
                      _tool('Star', RubberIcons.star, keys: 'S'),
                      _tool('Heart', RubberIcons.heart, keys: 'H'),
                      const RubberMenuSeparator(),
                      _tool('Duplicate', RubberIcons.copy, keys: 'Ctrl+D'),
                      _tool(
                        'Delete shape',
                        RubberIcons.trash,
                        keys: 'Del',
                        destructive: true,
                      ),
                    ],
                  ),
                  RubberMenubarMenu(
                    label: const Text('Arrange'),
                    shortcutStyle: RubberMenuShortcutStyle.keycaps,
                    children: [
                      _tool('Align left', RubberIcons.alignLeft, keys: 'Alt+A'),
                      _tool(
                        'Align center',
                        RubberIcons.alignCenter,
                        keys: 'Alt+H',
                      ),
                      _tool(
                        'Align right',
                        RubberIcons.alignRight,
                        keys: 'Alt+D',
                      ),
                      const RubberMenuSeparator(),
                      RubberMenuCheckboxItem(
                        value: _grid,
                        onChanged: (v) => setState(() => _grid = v),
                        child: const Text('Show grid'),
                      ),
                      RubberMenuCheckboxItem(
                        value: _snap,
                        onChanged: (v) => setState(() => _snap = v),
                        child: const Text('Snap to grid'),
                      ),
                    ],
                  ),
                  RubberMenubarMenu(
                    label: const Text('Zoom'),
                    children: [
                      RubberMenuRadioGroup<String>(
                        value: _zoom,
                        onChanged: (v) => setState(() => _zoom = v),
                        children: [
                          for (final z in ['50%', '100%', '200%'])
                            RubberMenuRadioItem(value: z, child: Text(z)),
                        ],
                      ),
                    ],
                  ),
                  const RubberMenubarMenu(
                    enabled: false,
                    label: Text('Plugins'),
                    children: [],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DemoCaption(
                'Last tool: $_editor. Grid ${_grid ? 'shown' : 'hidden'}, snap ${_snap ? 'on' : 'off'}, '
                'zoom $_zoom.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
