import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo itemDemo = Demo(
  name: 'Item',
  group: 'Display',
  description:
      'A flexible row with media, a title, a description and actions. Pressable items fade their rubber '
      'in on hover and squash when pressed; in a group, one rubber highlight slides like goo between rows.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ItemDemo();

class _ItemDemo extends StatefulWidget {
  const _ItemDemo();

  @override
  State<_ItemDemo> createState() => _ItemDemoState();
}

class _ItemDemoState extends State<_ItemDemo> {
  static const _people = [
    ('Ada Lovelace', 'ada@analytical.engine'),
    ('Grace Hopper', 'grace@cobol.dev'),
    ('Alan Turing', 'alan@bletchley.park'),
    ('Katherine Johnson', 'katherine@orbit.nasa'),
  ];

  String _status = 'Nothing pressed yet.';
  final Set<String> _invited = {};
  bool _following = false;

  void _say(String s) => setState(() => _status = s);

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DemoSection(
            title: 'Variants',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (variant, name) in const [
                  (RubberItemVariant.plain, 'Plain item'),
                  (RubberItemVariant.outline, 'Outline item'),
                  (RubberItemVariant.muted, 'Muted item'),
                ]) ...[
                  RubberItem(
                    variant: variant,
                    title: Text(name),
                    description: const Text(
                      'A simple item with a title and a description.',
                    ),
                    trailing: RubberButton(
                      size: RubberButtonSize.sm,
                      variant: RubberButtonVariant.outline,
                      onPressed: () => _say('$name: action'),
                      child: const Text('Action'),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                DemoCaption(_status),
              ],
            ),
          ),
          DemoSection(
            title: 'Avatar and button',
            child: RubberItem(
              variant: RubberItemVariant.outline,
              leading: const RubberAvatar(name: 'Evil Rabbit', size: 42),
              title: const Text('Evil Rabbit'),
              description: const Text('Last seen 5 months ago'),
              trailing: RubberButton(
                size: RubberButtonSize.sm,
                variant: _following
                    ? RubberButtonVariant.secondary
                    : RubberButtonVariant.primary,
                pill: true,
                leading: RubberIcon(
                  _following ? RubberIcons.check : RubberIcons.plus,
                ),
                onPressed: () => setState(() => _following = !_following),
                child: Text(_following ? 'Following' : 'Follow'),
              ),
            ),
          ),
          DemoSection(
            title: 'Link',
            description: 'The whole row is pressable (try Tab and Enter).',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberItem(
                  variant: RubberItemVariant.outline,
                  size: RubberItemSize.sm,
                  icon: const RubberIcon(RubberIcons.circleCheck),
                  title: const Text('Your profile has been verified.'),
                  trailing: const RubberIcon(RubberIcons.chevronRight),
                  onPressed: () => _say('Opened: profile'),
                ),
                const SizedBox(height: 12),
                RubberItem(
                  icon: const RubberIcon(RubberIcons.creditCard),
                  title: const Text('Billing'),
                  description: const Text(
                    'Manage payment methods and invoices.',
                  ),
                  trailing: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RubberBadge(
                        variant: RubberBadgeVariant.warning,
                        child: Text('Due'),
                      ),
                      SizedBox(width: 10),
                      RubberIcon(RubberIcons.chevronRight),
                    ],
                  ),
                  onPressed: () => _say('Opened: billing'),
                ),
              ],
            ),
          ),
          DemoSection(
            title: 'Group',
            description:
                'One container and one sliding highlight for the whole list.',
            child: RubberItemGroup(
              children: [
                for (final (name, email) in _people)
                  RubberItem(
                    leading: RubberAvatar(name: name, size: 38),
                    title: Text(name),
                    description: Text(email),
                    onPressed: () => _say('Opened: $name'),
                    trailing: _invited.contains(name)
                        ? const RubberBadge(
                            variant: RubberBadgeVariant.success,
                            child: Text('Invited'),
                          )
                        : RubberButton.icon(
                            icon: const RubberIcon(RubberIcons.plus),
                            semanticLabel: 'Invite $name',
                            variant: RubberButtonVariant.ghost,
                            pill: true,
                            onPressed: () => setState(() => _invited.add(name)),
                          ),
                  ),
              ],
            ),
          ),
          DemoSection(
            title: 'Small, muted group',
            child: RubberItemGroup(
              variant: RubberItemVariant.muted,
              children: [
                for (final (icon, name, detail) in const [
                  (RubberIcons.inbox, 'Inbox', '12 new'),
                  (RubberIcons.star, 'Starred', '3'),
                  (RubberIcons.file, 'Drafts', '1'),
                  (RubberIcons.trash, 'Trash', 'Empty'),
                ])
                  RubberItem(
                    size: RubberItemSize.sm,
                    icon: RubberIcon(icon),
                    title: Text(name),
                    trailing: DemoCaption(detail),
                    onPressed: () => _say('Opened: $name'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
