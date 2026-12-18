import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo contextMenuDemo = Demo(
  name: 'Context Menu',
  group: 'Navigation',
  description:
      'Displays a menu at the pointer, triggered by a right click or a long press. The area dents where '
      'you clicked, the rubber panel pops out right under the pointer and a goo blob follows the highlighted item.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ContextMenuDemo();

class _ContextMenuDemo extends StatefulWidget {
  const _ContextMenuDemo();

  @override
  State<_ContextMenuDemo> createState() => _ContextMenuDemoState();
}

class _ContextMenuDemoState extends State<_ContextMenuDemo> {
  final RubberController _well = RubberController();
  final Map<String, RubberController> _tiles = {};
  bool _bookmarks = true;
  bool _fullUrls = false;
  String _person = 'pedro';
  String _last = 'Right click (or long-press) the area.';
  String _fileAction = 'Right click a file.';

  void _pick(String what) => setState(() => _last = 'Selected: $what');

  RubberMenuItem _item(
    String label, {
    String? shortcut,
    bool enabled = true,
    bool destructive = false,
  }) => RubberMenuItem(
    inset: true,
    shortcut: shortcut,
    enabled: enabled,
    destructive: destructive,
    onSelected: () => _pick(label),
    child: Text(label),
  );

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Browser menu',
          description:
              'Shortcuts as rubber keycaps, a submenu, checkbox items and a radio group. Right click '
              'somewhere else in the area and the menu pops again at the new spot.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: RubberContextMenu(
                  width: 260,
                  shortcutStyle: RubberMenuShortcutStyle.keycaps,
                  onOpen: (position) => _well.poke(position, 1),
                  children: [
                    _item('Back', shortcut: '⌘['),
                    _item('Forward', shortcut: '⌘]', enabled: false),
                    _item('Reload', shortcut: '⌘R'),
                    RubberSubmenu(
                      inset: true,
                      label: const Text('More Tools'),
                      width: 210,
                      children: [
                        RubberMenuItem(
                          shortcut: '⇧⌘S',
                          onSelected: () => _pick('Save Page'),
                          child: const Text('Save Page...'),
                        ),
                        RubberMenuItem(
                          onSelected: () => _pick('Create Shortcut'),
                          child: const Text('Create Shortcut...'),
                        ),
                        RubberMenuItem(
                          onSelected: () => _pick('Name Window'),
                          child: const Text('Name Window...'),
                        ),
                        const RubberMenuSeparator(),
                        RubberMenuItem(
                          onSelected: () => _pick('Developer Tools'),
                          child: const Text('Developer Tools'),
                        ),
                        const RubberMenuSeparator(),
                        RubberMenuItem(
                          destructive: true,
                          onSelected: () => _pick('Delete'),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                    const RubberMenuSeparator(),
                    RubberMenuCheckboxItem(
                      value: _bookmarks,
                      shortcut: '⌘⇧B',
                      onChanged: (v) => setState(() => _bookmarks = v),
                      child: const Text('Show Bookmarks'),
                    ),
                    RubberMenuCheckboxItem(
                      value: _fullUrls,
                      onChanged: (v) => setState(() => _fullUrls = v),
                      child: const Text('Show Full URLs'),
                    ),
                    const RubberMenuSeparator(),
                    const RubberMenuLabel(inset: true, child: Text('People')),
                    RubberMenuRadioGroup<String>(
                      value: _person,
                      onChanged: (v) => setState(() => _person = v),
                      children: const [
                        RubberMenuRadioItem(
                          value: 'pedro',
                          child: Text('Pedro Duarte'),
                        ),
                        RubberMenuRadioItem(
                          value: 'colm',
                          child: Text('Colm Tuite'),
                        ),
                      ],
                    ),
                  ],
                  child: CustomPaint(
                    foregroundPainter: _DashedBorder(
                      color: theme.mutedForeground.withValues(alpha: 0.55),
                      radius: theme.radius,
                    ),
                    child: RubberBody(
                      controller: _well,
                      inset: true,
                      texture: RubberTexture.none,
                      elevation: 0,
                      child: SizedBox(
                        height: 160,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RubberIcon(
                                RubberIcons.moreHorizontal,
                                color: theme.mutedForeground,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Right click here',
                                style: theme.typography.large,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'or long-press on a touch screen',
                                style: theme.typography.muted.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DemoCaption(
                '$_last  Bookmarks: ${_bookmarks ? 'shown' : 'hidden'}, full URLs: '
                '${_fullUrls ? 'on' : 'off'}, person: ${_person == 'pedro' ? 'Pedro Duarte' : 'Colm Tuite'}.',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'On items',
          description: 'Each file has its own context menu. The tile you right click squishes.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DemoWrap(
                children: [
                  for (final (name, icon) in [
                    ('Designs', RubberIcons.folder),
                    ('Invoice.pdf', RubberIcons.file),
                    ('Goo.png', RubberIcons.image),
                  ])
                    _fileTile(theme, name, icon),
                ],
              ),
              const SizedBox(height: 12),
              DemoCaption(_fileAction),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fileTile(RubberThemeData theme, String name, RubberIcons icon) {
    final controller = _tiles.putIfAbsent(name, RubberController.new);
    void act(String action) => setState(() => _fileAction = '$action "$name".');
    return RubberContextMenu(
      onOpen: (position) => controller.poke(position, 0.8),
      children: [
        RubberMenuItem(
          leading: const RubberIcon(RubberIcons.eye),
          onSelected: () => act('Opened'),
          child: const Text('Open'),
        ),
        RubberMenuItem(
          leading: const RubberIcon(RubberIcons.pencil),
          onSelected: () => act('Renamed'),
          child: const Text('Rename'),
        ),
        RubberMenuItem(
          leading: const RubberIcon(RubberIcons.copy),
          onSelected: () => act('Duplicated'),
          child: const Text('Duplicate'),
        ),
        RubberSubmenu(
          leading: const RubberIcon(RubberIcons.share),
          label: const Text('Share'),
          children: [
            RubberMenuItem(
              onSelected: () => act('Mailed'),
              child: const Text('Email'),
            ),
            RubberMenuItem(
              onSelected: () => act('Copied a link to'),
              child: const Text('Copy link'),
            ),
          ],
        ),
        const RubberMenuSeparator(),
        RubberMenuItem(
          leading: const RubberIcon(RubberIcons.trash),
          destructive: true,
          onSelected: () => act('Deleted (not really)'),
          child: const Text('Delete'),
        ),
      ],
      child: RubberBody(
        controller: controller,
        color: theme.secondary,
        texture: RubberTexture.none,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: SizedBox(
          width: 96,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RubberIcon(icon, size: 28),
              const SizedBox(height: 8),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A dashed rounded outline drawn over the well.
class _DashedBorder extends CustomPainter {
  _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      const dash = 7.0, gap = 6.0;
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + dash, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) =>
      old.color != color || old.radius != radius;
}
