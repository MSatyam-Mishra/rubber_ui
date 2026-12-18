import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo itemDemo = Demo(
  name: 'Item',
  group: 'Display',
  description: 'A flexible row with media, a title, a description and actions. Pressable items fade their rubber '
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
                  (SlimeItemVariant.plain, 'Plain item'),
                  (SlimeItemVariant.outline, 'Outline item'),
                  (SlimeItemVariant.muted, 'Muted item'),
                ]) ...[
                  SlimeItem(
                    variant: variant,
                    title: Text(name),
                    description: const Text('A simple item with a title and a description.'),
                    trailing: SlimeButton(
                      size: SlimeButtonSize.sm,
                      variant: SlimeButtonVariant.outline,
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
            child: SlimeItem(
              variant: SlimeItemVariant.outline,
              leading: const SlimeAvatar(name: 'Evil Rabbit', size: 42),
              title: const Text('Evil Rabbit'),
              description: const Text('Last seen 5 months ago'),
              trailing: SlimeButton(
                size: SlimeButtonSize.sm,
                variant: _following ? SlimeButtonVariant.secondary : SlimeButtonVariant.primary,
                pill: true,
                leading: SlimeIcon(_following ? SlimeIcons.check : SlimeIcons.plus),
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
                SlimeItem(
                  variant: SlimeItemVariant.outline,
                  size: SlimeItemSize.sm,
                  icon: const SlimeIcon(SlimeIcons.circleCheck),
                  title: const Text('Your profile has been verified.'),
                  trailing: const SlimeIcon(SlimeIcons.chevronRight),
                  onPressed: () => _say('Opened: profile'),
                ),
                const SizedBox(height: 12),
                SlimeItem(
                  icon: const SlimeIcon(SlimeIcons.creditCard),
                  title: const Text('Billing'),
                  description: const Text('Manage payment methods and invoices.'),
                  trailing: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SlimeBadge(variant: SlimeBadgeVariant.warning, child: Text('Due')),
                      SizedBox(width: 10),
                      SlimeIcon(SlimeIcons.chevronRight),
                    ],
                  ),
                  onPressed: () => _say('Opened: billing'),
                ),
              ],
            ),
          ),
          DemoSection(
            title: 'Group',
            description: 'One container and one sliding highlight for the whole list.',
            child: SlimeItemGroup(
              children: [
                for (final (name, email) in _people)
                  SlimeItem(
                    leading: SlimeAvatar(name: name, size: 38),
                    title: Text(name),
                    description: Text(email),
                    onPressed: () => _say('Opened: $name'),
                    trailing: _invited.contains(name)
                        ? const SlimeBadge(variant: SlimeBadgeVariant.success, child: Text('Invited'))
                        : SlimeButton.icon(
                            icon: const SlimeIcon(SlimeIcons.plus),
                            semanticLabel: 'Invite $name',
                            variant: SlimeButtonVariant.ghost,
                            pill: true,
                            onPressed: () => setState(() => _invited.add(name)),
                          ),
                  ),
              ],
            ),
          ),
          DemoSection(
            title: 'Small, muted group',
            child: SlimeItemGroup(
              variant: SlimeItemVariant.muted,
              children: [
                for (final (icon, name, detail) in const [
                  (SlimeIcons.inbox, 'Inbox', '12 new'),
                  (SlimeIcons.star, 'Starred', '3'),
                  (SlimeIcons.file, 'Drafts', '1'),
                  (SlimeIcons.trash, 'Trash', 'Empty'),
                ])
                  SlimeItem(
                    size: SlimeItemSize.sm,
                    icon: SlimeIcon(icon),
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
