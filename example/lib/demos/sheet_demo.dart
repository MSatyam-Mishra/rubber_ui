import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo sheetDemo = Demo(
  name: 'Sheet',
  group: 'Overlays',
  description: 'A panel that springs in from any edge of the screen, overshoots and wobbles, its leading edge '
      'bulging as it lands. Drag it back to dismiss; pulling the other way only stretches the rubber.',
  builder: _build,
);

Widget _build(BuildContext context) => const _SheetDemo();

class _SheetDemo extends StatefulWidget {
  const _SheetDemo();

  @override
  State<_SheetDemo> createState() => _SheetDemoState();
}

class _SheetDemoState extends State<_SheetDemo> {
  final TextEditingController _name = TextEditingController(text: 'Pedro Duarte');
  final TextEditingController _username = TextEditingController(text: '@peduarte');
  String _profileResult = 'Nothing saved yet.';
  String _page = 'Home';

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _editProfile() async {
    final before = (_name.text, _username.text);
    final saved = await showSlimeSheet<bool>(
      context: context,
      builder: (context) => SlimeSheet(
        title: const Text('Edit profile'),
        description: const Text("Make changes to your profile here. Click save when you're done."),
        actions: [
          const SlimeDialogClose(child: Text('Cancel')),
          SlimeButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save changes')),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            const SlimeLabel('Name'),
            const SizedBox(height: 6),
            SlimeInput(controller: _name, autofocus: true),
            const SizedBox(height: 16),
            const SlimeLabel('Username'),
            const SizedBox(height: 6),
            SlimeInput(controller: _username),
          ],
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      if (saved == true) {
        _profileResult = 'Saved ${_name.text} (${_username.text}).';
      } else {
        _name.text = before.$1;
        _username.text = before.$2;
        _profileResult = 'Dismissed without saving.';
      }
    });
  }

  void _openSide(SlimeSide side) {
    showSlimeSheet<void>(
      context: context,
      side: side,
      builder: (context) {
        final type = SlimeTheme.of(context).typography;
        final vertical = side == SlimeSide.top || side == SlimeSide.bottom;
        return SlimeSheet(
          title: Text('From the ${side.name}'),
          description: Text(vertical
              ? 'Drag it ${side == SlimeSide.top ? 'up' : 'down'} to dismiss. Pulling the other way stretches it.'
              : 'Drag it ${side == SlimeSide.left ? 'left' : 'right'} to dismiss. Pulling the other way stretches it.'),
          actions: const [SlimeDialogClose(variant: SlimeButtonVariant.primary, child: Text('Done'))],
          child: Text(
            'Sheets complement the main content of the screen. A quick flick throws it away; a slow drag past '
            'the middle does too. Anything less springs back with a wobble.',
            style: type.muted.copyWith(height: 1.5),
          ),
        );
      },
    );
  }

  Future<void> _openNav() async {
    final picked = await showSlimeSheet<String>(
      context: context,
      side: SlimeSide.left,
      size: 300,
      builder: (context) => SlimeSheet(
        title: const Text('Slime Inc.'),
        description: const Text('Mobile navigation'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (icon, label) in _pages)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: SlimeButton(
                  variant: label == _page ? SlimeButtonVariant.secondary : SlimeButtonVariant.ghost,
                  expand: true,
                  leading: SlimeIcon(icon),
                  onPressed: () => Navigator.of(context).pop(label),
                  child: Align(alignment: Alignment.centerLeft, child: Text(label)),
                ),
              ),
          ],
        ),
      ),
    );
    if (!mounted || picked == null) return;
    setState(() => _page = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Edit profile',
          description: 'A form in a right sheet with its footer pinned to the bottom.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeButton(variant: SlimeButtonVariant.outline, onPressed: _editProfile, child: const Text('Open')),
              const SizedBox(height: 10),
              DemoCaption(_profileResult),
            ],
          ),
        ),
        DemoSection(
          title: 'Sides',
          description: 'Use side to choose the edge. Escape and the backdrop close every one of them.',
          child: DemoWrap(
            children: [
              for (final side in const [SlimeSide.top, SlimeSide.right, SlimeSide.bottom, SlimeSide.left])
                SlimeButton(
                  variant: SlimeButtonVariant.secondary,
                  onPressed: () => _openSide(side),
                  child: Text(side.name),
                ),
            ],
          ),
        ),
        DemoSection(
          title: 'Mobile navigation',
          description: 'A narrow left sheet that returns the page you picked.',
          child: Row(
            children: [
              SlimeButton.icon(
                icon: const SlimeIcon(SlimeIcons.menu),
                semanticLabel: 'Open navigation',
                onPressed: _openNav,
              ),
              const SizedBox(width: 12),
              Flexible(child: DemoCaption('Current page: $_page')),
            ],
          ),
        ),
      ],
    );
  }
}

const List<(SlimeIcons, String)> _pages = [
  (SlimeIcons.home, 'Home'),
  (SlimeIcons.inbox, 'Inbox'),
  (SlimeIcons.calendar, 'Calendar'),
  (SlimeIcons.search, 'Search'),
  (SlimeIcons.settings, 'Settings'),
];
