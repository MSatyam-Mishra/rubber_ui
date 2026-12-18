import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo bottomNavigationDemo = Demo(
  name: 'Bottom Navigation',
  group: 'Navigation',
  description:
      'A bar of destinations at the bottom of a phone app. One rubber blob slides to the picked '
      'destination like goo, its icon hops out and squashes as it lands, and the bar dimples under your finger. '
      'Tap the current destination again to splat it.',
  builder: _build,
);

Widget _build(BuildContext context) => const _BottomNavDemo();

class _BottomNavDemo extends StatefulWidget {
  const _BottomNavDemo();

  @override
  State<_BottomNavDemo> createState() => _BottomNavDemoState();
}

class _BottomNavDemoState extends State<_BottomNavDemo> {
  // Phone 1: floating bar with badges.
  String _tab = 'home';
  int _unread = 3;
  String _note = 'Tap the current tab again to jump back to the top.';
  final Map<String, ScrollController> _scrolls = {};

  // Phone 2: docked bar with a center action.
  String _tab2 = 'feed';
  final List<String> _posts = [
    'Stretched a rubber band to the moon',
    'Bounced twice, landed once',
  ];

  // Label modes.
  String _always = 'home';
  String _selected = 'search';
  String _never = 'heart';

  static const _ideas = [
    'Found a squeakier duck',
    'Jelly mould, version two',
    'The glitter gets everywhere',
    'Wobble test: passed',
    'New bounce record',
    'Today I squished a cloud',
  ];

  ScrollController _scroll(String tab) =>
      _scrolls.putIfAbsent(tab, ScrollController.new);

  @override
  void dispose() {
    for (final c in _scrolls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Floating, with badges',
          description:
              'A rubber capsule hovering above the edge. Opening Inbox clears its count; the dot on '
              'Profile is a RubberBadge.dot.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Phone(
                bar: RubberBottomNavBar<String>(
                  semanticLabel: 'Main navigation',
                  value: _tab,
                  onChanged: (v) => setState(() {
                    _tab = v;
                    if (v == 'inbox') _unread = 0;
                    _note = 'Opened ${_label(v)}.';
                  }),
                  onReselect: (v) {
                    final c = _scroll(v);
                    if (c.hasClients) {
                      c.animateTo(
                        0,
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                      );
                    }
                    setState(
                      () => _note =
                          '${_label(v)} again: scrolled back to the top.',
                    );
                  },
                  items: [
                    const RubberBottomNavItem(
                      value: 'home',
                      icon: RubberIcon(RubberIcons.home),
                      label: 'Home',
                    ),
                    const RubberBottomNavItem(
                      value: 'search',
                      icon: RubberIcon(RubberIcons.search),
                      label: 'Search',
                    ),
                    RubberBottomNavItem(
                      value: 'inbox',
                      icon: const RubberIcon(RubberIcons.inbox),
                      label: 'Inbox',
                      badge: _unread == 0
                          ? null
                          : RubberBadge(
                              variant: RubberBadgeVariant.destructive,
                              semanticLabel: '$_unread unread',
                              child: Text('$_unread'),
                            ),
                    ),
                    const RubberBottomNavItem(
                      value: 'me',
                      icon: RubberIcon(RubberIcons.user),
                      label: 'Profile',
                      badge: RubberBadge.dot(semanticLabel: 'New follower'),
                    ),
                  ],
                ),
                child: _Fade(
                  key: ValueKey(_tab),
                  child: _screen(context, _tab),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Flexible(child: DemoCaption(_note)),
                  if (_unread == 0) ...[
                    const SizedBox(width: 10),
                    RubberButton(
                      size: RubberButtonSize.sm,
                      variant: RubberButtonVariant.outline,
                      onPressed: () => setState(() => _unread = 3),
                      child: const Text('New messages'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Docked, with a center action',
          description:
              'A full-width slab glued to the bottom edge. Labels spring in only under the selected '
              'destination, and the round action bulges up out of the middle.',
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Phone(
              bar: RubberBottomNavBar<String>(
                semanticLabel: 'Feed navigation',
                style: RubberBottomNavStyle.docked,
                labels: RubberBottomNavLabels.selected,
                value: _tab2,
                onChanged: (v) => setState(() => _tab2 = v),
                action: RubberBottomNavAction(
                  icon: const RubberIcon(RubberIcons.plus),
                  semanticLabel: 'New post',
                  onPressed: () => setState(() {
                    _posts.insert(0, _ideas[_posts.length % _ideas.length]);
                    _tab2 = 'feed';
                  }),
                ),
                items: const [
                  RubberBottomNavItem(
                    value: 'feed',
                    icon: RubberIcon(RubberIcons.home),
                    label: 'Feed',
                  ),
                  RubberBottomNavItem(
                    value: 'explore',
                    icon: RubberIcon(RubberIcons.globe),
                    label: 'Explore',
                  ),
                  RubberBottomNavItem(
                    value: 'saved',
                    icon: RubberIcon(RubberIcons.heart),
                    label: 'Saved',
                  ),
                  RubberBottomNavItem(
                    value: 'settings',
                    icon: RubberIcon(RubberIcons.settings),
                    label: 'Settings',
                  ),
                ],
              ),
              child: _Fade(key: ValueKey(_tab2), child: _feedScreen(context)),
            ),
          ),
        ),
        DemoSection(
          title: 'Label modes and colors',
          description:
              'labels: always, selected or never (the names still reach screen readers). Any RubberColor '
              'works for the bar and for the blob.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 380,
                child: RubberBottomNavBar<String>(
                  value: _always,
                  onChanged: (v) => setState(() => _always = v),
                  margin: EdgeInsets.zero,
                  items: _plain,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 380,
                child: RubberBottomNavBar<String>(
                  value: _selected,
                  onChanged: (v) => setState(() => _selected = v),
                  labels: RubberBottomNavLabels.selected,
                  indicatorColor: RubberColor.bubblegum,
                  margin: EdgeInsets.zero,
                  items: _plain,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 320,
                child: RubberBottomNavBar<String>(
                  value: _never,
                  onChanged: (v) => setState(() => _never = v),
                  labels: RubberBottomNavLabels.never,
                  color: RubberTheme.of(context).glow
                      ? RubberColor.nebula
                      : RubberColor.frost,
                  indicatorColor: RubberColor.ocean,
                  margin: EdgeInsets.zero,
                  items: _plain,
                ),
              ),
              const SizedBox(height: 10),
              const DemoCaption(
                'Hover, press and drag across the bars: each dimple lands where your pointer does.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  static const _plain = [
    RubberBottomNavItem(
      value: 'home',
      icon: RubberIcon(RubberIcons.home),
      label: 'Home',
    ),
    RubberBottomNavItem(
      value: 'search',
      icon: RubberIcon(RubberIcons.search),
      label: 'Search',
    ),
    RubberBottomNavItem(
      value: 'heart',
      icon: RubberIcon(RubberIcons.heart),
      label: 'Likes',
    ),
    RubberBottomNavItem(
      value: 'bell',
      icon: RubberIcon(RubberIcons.bell),
      label: 'Alerts',
    ),
  ];

  static String _label(String tab) => switch (tab) {
    'home' => 'Home',
    'search' => 'Search',
    'inbox' => 'Inbox',
    _ => 'Profile',
  };

  Widget _screen(BuildContext context, String tab) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    final List<Widget> body;
    switch (tab) {
      case 'home':
        body = [
          Text('Good morning', style: type.h3),
          const SizedBox(height: 4),
          Text('Three bouncy things are waiting for you.', style: type.muted),
          const SizedBox(height: 16),
          for (final (title, sub, color) in const [
            ('Daily stretch', '5 min, very bouncy', RubberColor.lime),
            ('Rubber duck digest', 'Squeak of the week', RubberColor.honey),
            ('Glitter forecast', 'Sparkly, then wobbly', RubberColor.grape),
          ]) ...[
            RubberBody(
              color: color,
              squishiness: 0.5,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(sub, style: const TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i < 4; i++) _Line(widthFactor: 1 - i * 0.15),
        ];
      case 'search':
        body = [
          Text('Search', style: type.h3),
          const SizedBox(height: 12),
          const RubberInput(
            placeholder: 'Search rubber things',
            leading: RubberIcon(RubberIcons.search),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in [
                'Bouncy',
                'Glossy',
                'Squishy',
                'Jelly',
                'Matte',
                'Glitter',
              ])
                RubberBadge(
                  variant: RubberBadgeVariant.secondary,
                  child: Text(t),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Recent',
            style: type.small.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < 5; i++) _Line(widthFactor: 0.9 - (i % 3) * 0.2),
        ];
      case 'inbox':
        body = [
          Text('Inbox', style: type.h3),
          const SizedBox(height: 12),
          for (final (name, message) in const [
            ('Ada Bounce', 'The new jelly mould is here!'),
            ('Milo Squeak', 'Can you stretch the deadline?'),
            ('Ivy Gloss', 'Shiny update attached.'),
            ('Otto Wobble', 'Still wobbling from Friday.'),
            ('Pia Spring', 'Boing.'),
            ('Rex Rubber', 'Lunch at the bouncy castle?'),
            ('Sky Glitter', 'It got everywhere again.'),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  RubberAvatar(name: name, size: 36, interactive: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ];
      default:
        body = [
          const SizedBox(height: 12),
          const Center(
            child: RubberAvatar(
              name: 'Rae Bounce',
              size: 76,
              interactive: false,
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text('Rae Bounce', style: type.h4)),
          Center(child: Text('@raebounce', style: type.muted)),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final (n, what) in const [
                ('128', 'Bounces'),
                ('2.4k', 'Squeaks'),
                ('31', 'Wobbles'),
              ])
                Column(
                  children: [
                    Text(n, style: type.large),
                    Text(what, style: type.muted),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < 3; i++) _Line(widthFactor: 1 - i * 0.2),
        ];
    }
    return SingleChildScrollView(
      controller: _scroll(tab),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: body,
      ),
    );
  }

  Widget _feedScreen(BuildContext context) {
    final type = RubberTheme.of(context).typography;
    final title = switch (_tab2) {
      'feed' => 'Feed',
      'explore' => 'Explore',
      'saved' => 'Saved',
      _ => 'Settings',
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: type.h3),
          const SizedBox(height: 4),
          Text(
            _tab2 == 'feed'
                ? '${_posts.length} posts. Press + to add one.'
                : 'Nothing here yet. Try the Feed.',
            style: type.muted,
          ),
          const SizedBox(height: 14),
          if (_tab2 == 'feed')
            for (final (i, post) in _posts.take(6).indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _Post(text: post, fresh: i == 0),
              )
          else
            for (var i = 0; i < 6; i++) _Line(widthFactor: 1 - (i % 3) * 0.2),
        ],
      ),
    );
  }
}

/// A phone-shaped frame with the bar pinned to the bottom of the screen.
class _Phone extends StatelessWidget {
  const _Phone({required this.child, required this.bar});

  final Widget child;
  final Widget bar;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final edge = theme.foreground.withValues(alpha: theme.glow ? 0.14 : 0.1);
    return Container(
      width: 340,
      height: 620,
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.circular(42),
        border: Border.all(color: edge, width: 6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 88,
                height: 24,
                decoration: BoxDecoration(
                  color: edge,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: child),
            MediaQuery(
              // Pretend the phone has a home indicator under the bar.
              data: MediaQuery.of(context)
                  .copyWith(padding: const EdgeInsets.only(bottom: 8)),
              child: bar,
            ),
          ],
        ),
      ),
    );
  }
}

/// A new screen fades and rises in.
class _Fade extends StatelessWidget {
  const _Fade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - v)),
          child: child,
        ),
      ),
    );
  }
}

/// A placeholder line of text.
class _Line extends StatelessWidget {
  const _Line({required this.widthFactor});

  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: widthFactor,
        child: Container(
          height: 10,
          decoration: BoxDecoration(
            color: theme.foreground.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ),
    );
  }
}

class _Post extends StatelessWidget {
  const _Post({required this.text, required this.fresh});

  final String text;
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final row = Row(
      children: [
        const RubberIcon(RubberIcons.sparkles, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
    if (!fresh) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.foreground.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(theme.radius + 4),
        ),
        child: row,
      );
    }
    // The newest post drops in as rubber.
    return RubberBody(
      key: ValueKey(text),
      color: theme.primary,
      entrance: RubberEntrance.splat,
      squishiness: 0.6,
      padding: const EdgeInsets.all(14),
      child: row,
    );
  }
}
