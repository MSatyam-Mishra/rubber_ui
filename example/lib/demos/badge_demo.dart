import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo badgeDemo = Demo(
  name: 'Badge',
  group: 'Display',
  description:
      'A small capsule of rubber that labels, counts or flags something. When its content changes it '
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
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DemoSection(
          title: 'Variants',
          child: DemoWrap(
            children: [
              RubberBadge(child: Text('Badge')),
              RubberBadge(
                variant: RubberBadgeVariant.secondary,
                child: Text('Secondary'),
              ),
              RubberBadge(
                variant: RubberBadgeVariant.outline,
                child: Text('Outline'),
              ),
              RubberBadge(
                variant: RubberBadgeVariant.destructive,
                child: Text('Destructive'),
              ),
              RubberBadge(
                variant: RubberBadgeVariant.success,
                child: Text('Success'),
              ),
              RubberBadge(
                variant: RubberBadgeVariant.warning,
                child: Text('Warning'),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'With icons and numbers',
          child: DemoWrap(
            children: [
              const RubberBadge(
                variant: RubberBadgeVariant.success,
                leading: RubberIcon(RubberIcons.circleCheck),
                child: Text('Verified'),
              ),
              const RubberBadge(
                variant: RubberBadgeVariant.warning,
                leading: RubberIcon(RubberIcons.star),
                child: Text('Featured'),
              ),
              const RubberBadge(
                variant: RubberBadgeVariant.secondary,
                leading: RubberIcon(RubberIcons.clock),
                child: Text('Pending'),
              ),
              const RubberBadge(
                variant: RubberBadgeVariant.destructive,
                leading: RubberIcon(RubberIcons.circleAlert),
                child: Text('Failed'),
              ),
              const RubberBadge(child: Text('8')),
              const RubberBadge(
                variant: RubberBadgeVariant.destructive,
                child: Text('99+'),
              ),
              const RubberBadge(
                variant: RubberBadgeVariant.outline,
                child: Text('20+'),
              ),
              RubberBadge(
                color: RubberColor.ocean,
                texture: heartsTexture,
                child: const Text('Custom'),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Counter',
          description:
              'The count splats when it goes up and jiggles when it goes down.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Inbox', style: type.large),
                  const SizedBox(width: 10),
                  RubberBadge(
                    variant: _unread == 0
                        ? RubberBadgeVariant.secondary
                        : RubberBadgeVariant.primary,
                    child: Text(_unread > 99 ? '99+' : '$_unread'),
                  ),
                  const SizedBox(width: 28),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      RubberButton.icon(
                        icon: const RubberIcon(RubberIcons.mail),
                        semanticLabel: 'Messages, $_unread unread',
                        onPressed: () => setState(() => _unread = 0),
                      ),
                      if (_unread > 0)
                        Positioned(
                          top: -7,
                          right: -9,
                          child: IgnorePointer(
                            child: RubberBadge(
                              variant: RubberBadgeVariant.destructive,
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
                  RubberButton(
                    size: RubberButtonSize.sm,
                    leading: const RubberIcon(RubberIcons.plus),
                    onPressed: () => setState(() => _unread++),
                    child: const Text('New message'),
                  ),
                  RubberButton(
                    size: RubberButtonSize.sm,
                    variant: RubberButtonVariant.secondary,
                    leading: const RubberIcon(RubberIcons.minus),
                    onPressed: _unread == 0
                        ? null
                        : () => setState(() => _unread--),
                    child: const Text('Read one'),
                  ),
                  RubberButton(
                    size: RubberButtonSize.sm,
                    variant: RubberButtonVariant.ghost,
                    onPressed: _unread == 0
                        ? null
                        : () => setState(() => _unread = 0),
                    child: const Text('Mark all read'),
                  ),
                ],
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Notification dot',
          description: 'RubberBadge.dot pops in when it appears.',
          child: DemoWrap(
            spacing: 22,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  RubberButton.icon(
                    icon: const RubberIcon(RubberIcons.bell),
                    semanticLabel: _ping
                        ? 'Notifications, new'
                        : 'Notifications',
                    onPressed: () => setState(() => _ping = false),
                  ),
                  if (_ping)
                    const Positioned(
                      top: -2,
                      right: -2,
                      child: IgnorePointer(child: RubberBadge.dot(size: 12)),
                    ),
                ],
              ),
              RubberButton(
                size: RubberButtonSize.sm,
                variant: RubberButtonVariant.outline,
                onPressed: () => setState(() => _ping = !_ping),
                child: Text(_ping ? 'Clear dot' : 'Ping'),
              ),
              const Stack(
                clipBehavior: Clip.none,
                children: [
                  RubberAvatar(name: 'Ada Lovelace', size: 44),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: RubberBadge.dot(
                      variant: RubberBadgeVariant.success,
                      size: 12,
                      semanticLabel: 'Online',
                    ),
                  ),
                ],
              ),
              const Stack(
                clipBehavior: Clip.none,
                children: [
                  RubberAvatar(name: 'Grace Hopper', size: 44),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: RubberBadge.dot(
                      variant: RubberBadgeVariant.warning,
                      size: 12,
                      semanticLabel: 'Away',
                    ),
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
              for (final tag in const [
                'Glitter',
                'Bubbles',
                'Jelly',
                'Marble',
                'Matte',
              ])
                RubberBadge(
                  variant: _tags.contains(tag)
                      ? RubberBadgeVariant.primary
                      : RubberBadgeVariant.outline,
                  leading: _tags.contains(tag)
                      ? const RubberIcon(RubberIcons.check)
                      : null,
                  semanticLabel: '$tag filter',
                  onPressed: () => setState(
                    () => _tags.contains(tag)
                        ? _tags.remove(tag)
                        : _tags.add(tag),
                  ),
                  child: Text(tag),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
