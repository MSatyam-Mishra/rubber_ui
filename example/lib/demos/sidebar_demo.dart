import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo sidebarDemo = Demo(
  name: 'Sidebar',
  group: 'Navigation',
  description:
      'A composable app sidebar made of rubber. It folds into an icon rail with a jelly spring, '
      'sub-menus spring open, and one blob slides to whichever item is active.',
  builder: _build,
);

Widget _build(BuildContext context) => const _SidebarDemo();

typedef _Team = (String name, String plan, RubberIcons icon, RubberColor color);

const List<_Team> _teams = [
  ('Acme Inc', 'Enterprise', RubberIcons.command, RubberColor.holo),
  ('Acme Corp.', 'Startup', RubberIcons.sparkles, RubberColor.grape),
  ('Evil Corp.', 'Free', RubberIcons.globe, RubberColor.ocean),
];

/// Breadcrumbs for every page of the mini app.
const Map<String, List<String>> _crumbs = {
  'history': ['Platform', 'Playground', 'History'],
  'starred': ['Platform', 'Playground', 'Starred'],
  'playground-settings': ['Platform', 'Playground', 'Settings'],
  'models': ['Platform', 'Models'],
  'docs': ['Platform', 'Documentation'],
  'settings': ['Platform', 'Settings'],
  'design': ['Projects', 'Design Engineering'],
  'sales': ['Projects', 'Sales & Marketing'],
  'travel': ['Projects', 'Travel'],
};

class _SidebarDemo extends StatefulWidget {
  const _SidebarDemo();

  @override
  State<_SidebarDemo> createState() => _SidebarDemoState();
}

class _SidebarDemoState extends State<_SidebarDemo> {
  String _page = 'history';
  int _team = 0;
  bool _collapsed = false;
  final List<String> _extraProjects = [];
  String _mailbox = 'Inbox';

  List<String> get _crumb => _crumbs[_page] ?? ['Projects', _page];

  void _go(String page) => setState(() => _page = page);

  void _addProject() {
    if (_extraProjects.length >= 3) return;
    setState(() {
      _extraProjects.add('Side project ${_extraProjects.length + 1}');
      _page = _extraProjects.last;
    });
  }

  RubberSidebarItem _item(
    String id,
    String label,
    RubberIcons icon, {
    String? badge,
  }) => RubberSidebarItem(
    label: label,
    icon: RubberIcon(icon),
    badge: badge,
    active: _page == id,
    onPressed: () => _go(id),
  );

  RubberSidebarItem _sub(String id, String label) => RubberSidebarItem(
    label: label,
    active: _page == id,
    onPressed: () => _go(id),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'App shell',
          description:
              'Team switcher, grouped navigation with a nested sub-menu, a collapsible group and a user '
              'menu in the footer. Narrow windows turn the sidebar into an overlay.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Frame(
                height: 560,
                child: RubberSidebarLayout(
                  onCollapsedChanged: (v) => setState(() => _collapsed = v),
                  sidebar: RubberSidebar(
                    header: _TeamSwitcher(
                      team: _team,
                      onChanged: (i) => setState(() => _team = i),
                    ),
                    footer: const _UserMenu(),
                    children: [
                      RubberSidebarGroup(
                        label: 'Platform',
                        children: [
                          RubberSidebarItem(
                            label: 'Playground',
                            icon: const RubberIcon(RubberIcons.terminal),
                            initiallyOpen: true,
                            items: [
                              _sub('history', 'History'),
                              _sub('starred', 'Starred'),
                              _sub('playground-settings', 'Settings'),
                            ],
                          ),
                          _item(
                            'models',
                            'Models',
                            RubberIcons.sparkles,
                            badge: 'New',
                          ),
                          _item('docs', 'Documentation', RubberIcons.file),
                          _item('settings', 'Settings', RubberIcons.settings),
                        ],
                      ),
                      RubberSidebarGroup(
                        label: 'Projects',
                        collapsible: true,
                        action: _TinyAction(
                          icon: RubberIcons.plus,
                          semanticLabel: 'Add project',
                          onPressed: _extraProjects.length >= 3
                              ? null
                              : _addProject,
                        ),
                        children: [
                          _item(
                            'design',
                            'Design Engineering',
                            RubberIcons.layers,
                          ),
                          _item(
                            'sales',
                            'Sales & Marketing',
                            RubberIcons.chart,
                          ),
                          _item('travel', 'Travel', RubberIcons.globe),
                          for (final p in _extraProjects)
                            _item(p, p, RubberIcons.folder),
                        ],
                      ),
                    ],
                  ),
                  child: _Content(crumb: _crumb, team: _teams[_team].$1),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DemoCaption(
                    _collapsed ? 'Collapsed to the icon rail.' : 'Expanded.',
                  ),
                  const DemoCaption('Toggle with the panel button or'),
                  RubberKbdGroup.keys(const ['Ctrl', 'B']),
                ],
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Right side, starts as a rail',
          description:
              'side: RubberSidebarSide.right with defaultCollapsed: true. The rail shows icons only; '
              'labels and badges slide back in as it expands.',
          child: _Frame(
            height: 320,
            child: RubberSidebarLayout(
              side: RubberSidebarSide.right,
              defaultCollapsed: true,
              enableShortcut: false,
              width: 220,
              sidebar: RubberSidebar(
                children: [
                  RubberSidebarGroup(
                    label: 'Mail',
                    children: [
                      for (final (label, icon, badge) in const [
                        ('Inbox', RubberIcons.inbox, '12'),
                        ('Starred', RubberIcons.star, null),
                        ('Sent', RubberIcons.mail, null),
                        ('Trash', RubberIcons.trash, '3'),
                      ])
                        RubberSidebarItem(
                          label: label,
                          icon: RubberIcon(icon),
                          badge: badge,
                          active: _mailbox == label,
                          onPressed: () => setState(() => _mailbox = label),
                        ),
                    ],
                  ),
                ],
              ),
              child: Builder(
                builder: (context) {
                  final theme = RubberTheme.of(context);
                  return Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _mailbox,
                                style: theme.typography.h4,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const RubberSidebarTrigger(),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: RubberBody(
                            inset: true,
                            interactive: false,
                            color: theme.surface,
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: Text(
                                'No messages in ${_mailbox.toLowerCase()}.',
                                textAlign: TextAlign.center,
                                style: theme.typography.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A rounded window that hosts a mini app.
class _Frame extends StatelessWidget {
  const _Frame({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final radius = BorderRadius.circular(theme.radius + 8);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: theme.foreground.withValues(alpha: 0.1)),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: Color.alphaBlend(
            theme.foreground.withValues(alpha: 0.025),
            theme.background,
          ),
          child: SizedBox(height: height, width: double.infinity, child: child),
        ),
      ),
    );
  }
}

/// The page next to the sidebar: trigger, breadcrumb and a few wells.
class _Content extends StatelessWidget {
  const _Content({required this.crumb, required this.team});

  final List<String> crumb;
  final String team;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    final muted = type.muted.copyWith(fontSize: 13.5);
    Widget well(String label, String value) => Expanded(
      child: RubberBody(
        inset: true,
        interactive: false,
        color: theme.surface,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: muted.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(value, maxLines: 1, style: type.h4),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 16, 4),
          child: Row(
            children: [
              const RubberSidebarTrigger(),
              const SizedBox(width: 6),
              SizedBox(
                height: 18,
                child: const RubberSeparator(axis: Axis.vertical),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      for (final (i, part) in crumb.indexed)
                        if (i < crumb.length - 1)
                          TextSpan(text: '$part  /  ', style: muted)
                        else
                          TextSpan(
                            text: part,
                            style: type.body.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 84,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      well('Runs today', '128'),
                      const SizedBox(width: 12),
                      well('Tokens', '1.2M'),
                      const SizedBox(width: 12),
                      well('Latency', '340 ms'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: RubberBody(
                    inset: true,
                    interactive: false,
                    color: theme.surface,
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              crumb.last,
                              textAlign: TextAlign.center,
                              style: type.h3,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$team workspace. Pick another page in the sidebar and watch the blob slide over.',
                              textAlign: TextAlign.center,
                              style: muted.copyWith(height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A small rubber logo square.
class _Logo extends StatelessWidget {
  const _Logo({required this.team, this.size = 32});

  final _Team team;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = team.$4;
    return SizedBox.square(
      dimension: size,
      child: RubberBody(
        color: color,
        interactive: false,
        elevation: 0.6,
        borderRadius: size * 0.28,
        child: Center(
          child: RubberIcon(team.$3, size: size * 0.5, color: color.on),
        ),
      ),
    );
  }
}

class _TeamSwitcher extends StatelessWidget {
  const _TeamSwitcher({required this.team, required this.onChanged});

  final int team;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final current = _teams[team];
    return RubberPopover(
      align: RubberAlign.start,
      width: 240,
      padding: const EdgeInsets.all(8),
      builder: (context, controller) => RubberSidebarItem(
        label: current.$1,
        subtitle: current.$2,
        size: RubberSidebarItemSize.lg,
        icon: _Logo(team: current),
        trailing: const RubberIcon(RubberIcons.chevronsUpDown),
        onPressed: controller.toggle,
      ),
      contentBuilder: (context, controller) {
        final type = RubberTheme.of(context).typography;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
              child: Text(
                'Teams',
                style: type.muted.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final (i, t) in _teams.indexed)
              RubberButton(
                variant: i == team
                    ? RubberButtonVariant.secondary
                    : RubberButtonVariant.ghost,
                expand: true,
                leading: _Logo(team: t, size: 22),
                trailing: i == team
                    ? const RubberIcon(RubberIcons.check)
                    : null,
                onPressed: () {
                  controller.close();
                  onChanged(i);
                },
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(t.$1),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _UserMenu extends StatelessWidget {
  const _UserMenu();

  @override
  Widget build(BuildContext context) {
    return RubberPopover(
      side: RubberSide.top,
      align: RubberAlign.start,
      width: 230,
      padding: const EdgeInsets.all(8),
      builder: (context, controller) => RubberSidebarItem(
        label: 'shadcn',
        subtitle: 'm@example.com',
        size: RubberSidebarItemSize.lg,
        icon: const RubberAvatar(name: 'shadcn', size: 32, interactive: false),
        trailing: const RubberIcon(RubberIcons.chevronsUpDown),
        onPressed: controller.toggle,
      ),
      contentBuilder: (context, controller) {
        Widget entry(RubberIcons icon, String label) => RubberButton(
          variant: RubberButtonVariant.ghost,
          expand: true,
          leading: RubberIcon(icon),
          onPressed: controller.close,
          child: Align(alignment: Alignment.centerLeft, child: Text(label)),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            entry(RubberIcons.user, 'Account'),
            entry(RubberIcons.creditCard, 'Billing'),
            entry(RubberIcons.bell, 'Notifications'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: RubberSeparator(),
            ),
            entry(RubberIcons.logOut, 'Log out'),
          ],
        );
      },
    );
  }
}

/// A tiny icon button for a group label row.
class _TinyAction extends StatelessWidget {
  const _TinyAction({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
  });

  final RubberIcons icon;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Opacity(
            opacity: enabled ? 1 : 0.35,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: RubberIcon(icon),
            ),
          ),
        ),
      ),
    );
  }
}
