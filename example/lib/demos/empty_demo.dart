import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo emptyDemo = Demo(
  name: 'Empty',
  group: 'Display',
  description:
      'An empty state with an icon, a title, a description and actions. The icon sits in a big blob of '
      'jelly that idly bobs and breathes; tap it and it splats.',
  builder: _build,
);

Widget _build(BuildContext context) => const _EmptyDemo();

class _EmptyDemo extends StatefulWidget {
  const _EmptyDemo();

  @override
  State<_EmptyDemo> createState() => _EmptyDemoState();
}

class _EmptyDemoState extends State<_EmptyDemo> {
  final TextEditingController _search = TextEditingController(
    text: 'glow-in-the-dark duck',
  );
  final List<String> _projects = [];
  bool _caughtUp = true;

  static const _catalog = [
    'Rubber duck',
    'Bouncy ball',
    'Jelly mould',
    'Squeaky hammer',
    'Glitter rubber',
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final query = _search.text.trim().toLowerCase();
    final results = [
      for (final c in _catalog)
        if (c.toLowerCase().contains(query)) c,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'No projects yet',
          child: _projects.isEmpty
              ? RubberEmpty(
                  media: const RubberIcon(RubberIcons.folder),
                  title: const Text('No projects yet'),
                  description: const Text(
                    "You haven't created any projects yet. Get started by creating your first project.",
                  ),
                  actions: [
                    RubberButton(
                      leading: const RubberIcon(RubberIcons.plus),
                      onPressed: () =>
                          setState(() => _projects.add('Untitled project')),
                      child: const Text('Create project'),
                    ),
                    RubberButton(
                      variant: RubberButtonVariant.outline,
                      leading: const RubberIcon(RubberIcons.download),
                      onPressed: () =>
                          setState(() => _projects.add('Imported project')),
                      child: const Text('Import project'),
                    ),
                  ],
                  footer: RubberButton(
                    variant: RubberButtonVariant.link,
                    size: RubberButtonSize.sm,
                    trailing: const RubberIcon(RubberIcons.arrowRight),
                    onPressed: () {},
                    child: const Text('Learn more'),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final p in _projects)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: RubberItem(
                          variant: RubberItemVariant.outline,
                          icon: const RubberIcon(RubberIcons.folder),
                          title: Text(p),
                          description: const Text('Created just now'),
                        ),
                      ),
                    RubberButton(
                      variant: RubberButtonVariant.ghost,
                      size: RubberButtonSize.sm,
                      leading: const RubberIcon(RubberIcons.trash),
                      onPressed: () => setState(_projects.clear),
                      child: const Text('Delete all projects'),
                    ),
                  ],
                ),
        ),
        DemoSection(
          title: 'No results (outlined)',
          description: 'Search the catalog; anything that matches nothing shows the empty state.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: RubberInput(
                  controller: _search,
                  placeholder: 'Search toys...',
                  leading: const RubberIcon(RubberIcons.search),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: 16),
              if (results.isEmpty)
                RubberEmpty(
                  outlined: true,
                  color: theme.secondary,
                  media: const RubberIcon(RubberIcons.search),
                  title: const Text('No results found'),
                  description: Text(
                    'Nothing matches "${_search.text.trim()}". Try a different search.',
                  ),
                  actions: [
                    RubberButton(
                      variant: RubberButtonVariant.secondary,
                      onPressed: () => setState(_search.clear),
                      child: const Text('Clear search'),
                    ),
                  ],
                )
              else
                DemoWrap(
                  spacing: 8,
                  children: [
                    for (final r in results)
                      RubberBadge(
                        variant: RubberBadgeVariant.secondary,
                        child: Text(r),
                      ),
                  ],
                ),
            ],
          ),
        ),
        DemoSection(
          title: 'Compact, inside a card',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 340,
              child: RubberCard(
                title: const Text('Notifications'),
                description: Text(
                  _caughtUp ? 'Nothing new.' : 'You have 1 unread message.',
                ),
                action: RubberButton.icon(
                  icon: const RubberIcon(RubberIcons.refresh),
                  semanticLabel: 'Refresh',
                  variant: RubberButtonVariant.ghost,
                  onPressed: () => setState(() => _caughtUp = !_caughtUp),
                ),
                child: _caughtUp
                    ? RubberEmpty(
                        compact: true,
                        color: RubberColor.lime,
                        media: const RubberIcon(RubberIcons.bell),
                        title: const Text("You're all caught up"),
                        description: const Text(
                          'New notifications will show up here.',
                        ),
                      )
                    : const RubberItem(
                        variant: RubberItemVariant.muted,
                        size: RubberItemSize.sm,
                        icon: RubberIcon(RubberIcons.mail),
                        title: Text('A duck sent you a quack'),
                        description: Text('2 minutes ago'),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
