import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo cardDemo = Demo(
  name: 'Card',
  group: 'Display',
  description: 'A slab of surface rubber with a header, content and footer. Cards stay calm so forms inside them '
      'are easy to use; pressable cards lift on hover, squash when pressed and wobble back.',
  builder: _build,
);

Widget _build(BuildContext context) => const _CardDemo();

class _CardDemo extends StatefulWidget {
  const _CardDemo();

  @override
  State<_CardDemo> createState() => _CardDemoState();
}

class _CardDemoState extends State<_CardDemo> {
  bool _push = true;
  final List<(String, String)> _notifications = [
    ('Your call has been confirmed.', '1 hour ago'),
    ('You have a new message!', '1 hour ago'),
    ('Your subscription is expiring soon!', '2 hours ago'),
  ];
  String _plan = 'Pro';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DemoSection(title: 'Login', child: Align(alignment: Alignment.centerLeft, child: _LoginCard())),
        DemoSection(
          title: 'Notifications',
          child: Align(alignment: Alignment.centerLeft, child: _notificationsCard(context)),
        ),
        DemoSection(
          title: 'Pricing',
          description: 'Pressable cards: pick a plan.',
          child: Wrap(
            spacing: 20,
            runSpacing: 20,
            children: [
              _planCard(
                context,
                name: 'Starter',
                price: r'$0',
                blurb: 'For tinkering with a single rubber duck.',
                features: const ['1 project', 'Community support', 'Glitter texture'],
              ),
              _planCard(
                context,
                name: 'Pro',
                price: r'$19',
                blurb: 'Everything you need to ship squishy apps.',
                features: const ['Unlimited projects', 'Every texture and finish', 'Priority wobble support'],
                popular: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _notificationsCard(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final n = _notifications.length;
    return SizedBox(
      width: 380,
      child: SlimeCard(
        title: const Text('Notifications'),
        description: Text(n == 0 ? 'You are all caught up.' : 'You have $n unread message${n == 1 ? '' : 's'}.'),
        action: SlimeBadge(variant: n == 0 ? SlimeBadgeVariant.secondary : SlimeBadgeVariant.destructive, child: Text('$n')),
        footer: SlimeButton(
          expand: true,
          leading: const SlimeIcon(SlimeIcons.check),
          onPressed: n == 0 ? null : () => setState(_notifications.clear),
          child: const Text('Mark all as read'),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SlimeBody(
              inset: true,
              texture: SlimeTexture.none,
              elevation: 0,
              interactive: false,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const SlimeIcon(SlimeIcons.bell, size: 18),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Push notifications', style: TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          'Send notifications to device.',
                          style: theme.typography.small.copyWith(color: theme.mutedForeground, fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SlimeCheckbox(
                    value: _push,
                    semanticLabel: 'Push notifications',
                    onChanged: (v) => setState(() => _push = v ?? false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            for (final (title, time) in _notifications)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 5, right: 14),
                      child: SlimeBadge.dot(color: SlimeColor.ocean, size: 10, ringColor: Color(0x00000000)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3)),
                          const SizedBox(height: 2),
                          Text(time, style: theme.typography.small.copyWith(color: theme.mutedForeground)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _planCard(
    BuildContext context, {
    required String name,
    required String price,
    required String blurb,
    required List<String> features,
    bool popular = false,
  }) {
    final theme = SlimeTheme.of(context);
    final selected = _plan == name;
    return SizedBox(
      width: 260,
      child: SlimeCard(
        onPressed: () => setState(() => _plan = name),
        semanticLabel: '$name plan${selected ? ', selected' : ''}',
        color: selected ? theme.primary : null,
        title: Text(name),
        description: Text(blurb),
        action: popular ? const SlimeBadge(variant: SlimeBadgeVariant.warning, child: Text('Popular')) : null,
        footer: Row(
          children: [
            SlimeIcon(selected ? SlimeIcons.circleCheck : SlimeIcons.circle, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(selected ? 'Current plan' : 'Choose $name', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: price, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1)),
                  const TextSpan(text: ' / month', style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final f in features)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const SlimeIcon(SlimeIcons.check, size: 16),
                    const SizedBox(width: 10),
                    Expanded(child: Text(f)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 380,
      child: SlimeCard(
        title: const Text('Login to your account'),
        description: const Text('Enter your email below to login to your account.'),
        action: SlimeButton(
          variant: SlimeButtonVariant.link,
          size: SlimeButtonSize.sm,
          onPressed: () {},
          child: const Text('Sign up'),
        ),
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SlimeButton(expand: true, onPressed: () {}, child: const Text('Login')),
            const SizedBox(height: 10),
            SlimeButton(
              expand: true,
              variant: SlimeButtonVariant.outline,
              leading: const SlimeIcon(SlimeIcons.globe),
              onPressed: () {},
              child: const Text('Login with Google'),
            ),
          ],
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SlimeLabel('Email'),
            SizedBox(height: 8),
            SlimeInput(placeholder: 'm@example.com', keyboardType: TextInputType.emailAddress),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: SlimeLabel('Password')),
                _ForgotLink(),
              ],
            ),
            SizedBox(height: 8),
            SlimeInput(obscureText: true),
          ],
        ),
      ),
    );
  }
}

class _ForgotLink extends StatelessWidget {
  const _ForgotLink();

  @override
  Widget build(BuildContext context) {
    return SlimeButton(
      variant: SlimeButtonVariant.link,
      size: SlimeButtonSize.sm,
      onPressed: () {},
      child: const Text('Forgot your password?'),
    );
  }
}
