import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo badgeDemo = Demo(
  name: 'Badge',
  group: 'Display',
  description: 'A small capsule of rubber that labels, counts or flags something. When its content changes it '
      'splats: it pops bigger, stretches tall, lands and wobbles.',
  builder: _build,
);

Widget _build(BuildContext context) => const _BadgeDemo();

class _BadgeDemo extends StatefulWidget {
  const _BadgeDemo();

  @override
  State<_BadgeDemo> createState() => _BadgeDemoState();
}

class _BadgeDemoState extends State<_BadgeDemo> {
  int _unread = 3;
  bool _ping = true;
  final Set<String> _tags = {'Glitter'};

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final type = theme.typography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DemoSection(
          title: 'Variants',
          child: DemoWrap(
            children: [
              SlimeBadge(child: Text('Badge')),
              SlimeBadge(variant: SlimeBadgeVariant.secondary, child: Text('Secondary')),
              SlimeBadge(variant: SlimeBadgeVariant.outline, child: Text('Outline')),
              SlimeBadge(variant: SlimeBadgeVariant.destructive, child: Text('Destructive')),
              SlimeBadge(variant: SlimeBadgeVariant.success, child: Text('Success')),
              SlimeBadge(variant: SlimeBadgeVariant.warning, child: Text('Warning')),
            ],
          ),
        ),
        DemoSection(
          title: 'With icons and numbers',
          child: DemoWrap(
            children: [
              const SlimeBadge(
                variant: SlimeBadgeVariant.success,
                leading: SlimeIcon(SlimeIcons.circleCheck),
                child: Text('Verified'),
              ),
              const SlimeBadge(
                variant: SlimeBadgeVariant.warning,
                leading: SlimeIcon(SlimeIcons.star),
                child: Text('Featured'),
              ),
              const SlimeBadge(
                variant: SlimeBadgeVariant.secondary,
                leading: SlimeIcon(SlimeIcons.clock),
                child: Text('Pending'),
              ),
              const SlimeBadge(
                variant: SlimeBadgeVariant.destructive,
                leading: SlimeIcon(SlimeIcons.circleAlert),
                child: Text('Failed'),
              ),
              const SlimeBadge(child: Text('8')),
              const SlimeBadge(variant: SlimeBadgeVariant.destructive, child: Text('99+')),
              const SlimeBadge(variant: SlimeBadgeVariant.outline, child: Text('20+')),
              SlimeBadge(color: SlimeColor.ocean, texture: heartsTexture, child: const Text('Custom')),
            ],
          ),
        ),
        DemoSection(
          title: 'Counter',
          description: 'The count splats when it goes up and jiggles when it goes down.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Inbox', style: type.large),
                  const SizedBox(width: 10),
                  SlimeBadge(
                    variant: _unread == 0 ? SlimeBadgeVariant.secondary : SlimeBadgeVariant.primary,
                    child: Text(_unread > 99 ? '99+' : '$_unread'),
                  ),
                  const SizedBox(width: 28),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      SlimeButton.icon(
                        icon: const SlimeIcon(SlimeIcons.mail),
                        semanticLabel: 'Messages, $_unread unread',
                        onPressed: () => setState(() => _unread = 0),
                      ),
                      if (_unread > 0)
                        Positioned(
                          top: -7,
                          right: -9,
                          child: IgnorePointer(
                            child: SlimeBadge(
                              variant: SlimeBadgeVariant.destructive,
                              ringColor: theme.background,
                              child: Text(_unread > 99 ? '99+' : '$_unread'),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              DemoWrap(
                children: [
                  SlimeButton(
                    size: SlimeButtonSize.sm,
                    leading: const SlimeIcon(SlimeIcons.plus),
                    onPressed: () => setState(() => _unread++),
                    child: const Text('New message'),
                  ),
                  SlimeButton(
                    size: SlimeButtonSize.sm,
                    variant: SlimeButtonVariant.secondary,
                    leading: const SlimeIcon(SlimeIcons.minus),
                    onPressed: _unread == 0 ? null : () => setState(() => _unread--),
                    child: const Text('Read one'),
                  ),
                  SlimeButton(
                    size: SlimeButtonSize.sm,
                    variant: SlimeButtonVariant.ghost,
                    onPressed: _unread == 0 ? null : () => setState(() => _unread = 0),
                    child: const Text('Mark all read'),
                  ),
                ],
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Notification dot',
          description: 'SlimeBadge.dot pops in when it appears.',
          child: DemoWrap(
            spacing: 22,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  SlimeButton.icon(
                    icon: const SlimeIcon(SlimeIcons.bell),
                    semanticLabel: _ping ? 'Notifications, new' : 'Notifications',
                    onPressed: () => setState(() => _ping = false),
                  ),
                  if (_ping)
                    const Positioned(
                      top: -2,
                      right: -2,
                      child: IgnorePointer(child: SlimeBadge.dot(size: 12)),
                    ),
                ],
              ),
              SlimeButton(
                size: SlimeButtonSize.sm,
                variant: SlimeButtonVariant.outline,
                onPressed: () => setState(() => _ping = !_ping),
                child: Text(_ping ? 'Clear dot' : 'Ping'),
              ),
              const Stack(
                clipBehavior: Clip.none,
                children: [
                  SlimeAvatar(name: 'Ada Lovelace', size: 44),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: SlimeBadge.dot(variant: SlimeBadgeVariant.success, size: 12, semanticLabel: 'Online'),
                  ),
                ],
              ),
              const Stack(
                clipBehavior: Clip.none,
                children: [
                  SlimeAvatar(name: 'Grace Hopper', size: 44),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: SlimeBadge.dot(variant: SlimeBadgeVariant.warning, size: 12, semanticLabel: 'Away'),
                  ),
                ],
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Pressable',
          description: 'With onPressed a badge is a focusable rubber chip (try Tab and Space).',
          child: DemoWrap(
            spacing: 10,
            children: [
              for (final tag in const ['Glitter', 'Bubbles', 'Jelly', 'Marble', 'Matte'])
                SlimeBadge(
                  variant: _tags.contains(tag) ? SlimeBadgeVariant.primary : SlimeBadgeVariant.outline,
                  leading: _tags.contains(tag) ? const SlimeIcon(SlimeIcons.check) : null,
                  semanticLabel: '$tag filter',
                  onPressed: () => setState(() => _tags.contains(tag) ? _tags.remove(tag) : _tags.add(tag)),
                  child: Text(tag),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
