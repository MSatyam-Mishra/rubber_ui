import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo radioGroupDemo = Demo(
  name: 'Radio Group',
  group: 'Forms',
  description: 'A set of options where only one can be chosen. The selected dot is a single rubber ball that '
      'travels from well to well like goo, stretching on the way and wobbling into place. Use the arrow keys too.',
  builder: _build,
);

Widget _build(BuildContext context) => const _RadioGroupDemo();

class _RadioGroupDemo extends StatefulWidget {
  const _RadioGroupDemo();

  @override
  State<_RadioGroupDemo> createState() => _RadioGroupDemoState();
}

enum _Notify { all, mentions, none }

class _Plan {
  const _Plan(this.name, this.blurb, this.price);

  final String name;
  final String blurb;
  final String price;
}

class _RadioGroupDemoState extends State<_RadioGroupDemo> {
  _Notify _notify = _Notify.mentions;
  String _plan = 'pro';
  String _size = 'm';
  String? _density;

  static const _plans = {
    'starter': _Plan('Starter', 'For side projects. 1 workspace, community support.', r'$0'),
    'pro': _Plan('Pro', 'For growing teams. Unlimited workspaces and priority support.', r'$12'),
    'team': _Plan('Team', 'For organisations. SSO, audit log and a dedicated slime wrangler.', r'$29'),
  };

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Notification preferences',
          description: 'Tap an option, or focus the group with Tab and use the arrow keys.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeRadioGroup<_Notify>(
                semanticLabel: 'Notify me about',
                value: _notify,
                onChanged: (v) => setState(() => _notify = v),
                items: const [
                  SlimeRadioGroupItem(value: _Notify.all, label: Text('All new messages')),
                  SlimeRadioGroupItem(
                    value: _Notify.mentions,
                    label: Text('Direct messages and mentions'),
                    description: Text('Only when someone talks to you directly.'),
                  ),
                  SlimeRadioGroupItem(value: _Notify.none, label: Text('Nothing')),
                ],
              ),
              const SizedBox(height: 14),
              DemoCaption('Selected: ${_notify.name}'),
            ],
          ),
        ),
        DemoSection(
          title: 'Plan cards',
          description: 'Each option is a rubber card that lights up when chosen.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SlimeRadioGroup<String>(
                semanticLabel: 'Plan',
                value: _plan,
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                onChanged: (v) => setState(() => _plan = v),
                items: [
                  for (final key in _plans.keys) SlimeRadioGroupItem(value: key, semanticLabel: _plans[key]!.name),
                ],
                itemBuilder: (context, item, selected, radio) {
                  final plan = _plans[item.value]!;
                  return TweenAnimationBuilder<double>(
                    tween: Tween(end: selected ? 1 : 0),
                    duration: const Duration(milliseconds: 220),
                    builder: (context, t, child) => SlimeBody(
                      color: SlimeColor.lerp(
                        theme.surface,
                        theme.brightness == Brightness.dark
                            ? SlimeColor.lerp(theme.secondary, theme.primary, 0.22)
                                .copyWith(on: theme.secondary.on)
                            : theme.secondary,
                        t,
                      ),
                      elevation: 0.7 + 0.8 * t,
                      ringColor: theme.focusRing.withValues(alpha: 0.75 * t),
                      ringWidth: 1.5,
                      padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
                      child: child,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(padding: const EdgeInsets.only(top: 1), child: radio),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(plan.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text(
                                plan.blurb,
                                style: theme.typography.small.copyWith(
                                  color: theme.mutedForeground,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text.rich(
                          TextSpan(
                            text: plan.price,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            children: [
                              TextSpan(
                                text: '/mo',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: theme.mutedForeground),
                              ),
                            ],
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
        DemoSection(
          title: 'Horizontal, with a disabled option',
          description: 'Extra large is sold out, so the ball skips it.',
          child: SlimeRadioGroup<String>(
            semanticLabel: 'Size',
            direction: Axis.horizontal,
            value: _size,
            onChanged: (v) => setState(() => _size = v),
            items: const [
              SlimeRadioGroupItem(value: 's', label: Text('Small')),
              SlimeRadioGroupItem(value: 'm', label: Text('Medium')),
              SlimeRadioGroupItem(value: 'l', label: Text('Large')),
              SlimeRadioGroupItem(value: 'xl', label: Text('Extra large'), enabled: false),
            ],
          ),
        ),
        DemoSection(
          title: 'Invalid and disabled',
          child: DemoWrap(
            spacing: 48,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SlimeRadioGroup<String>(
                    semanticLabel: 'Density',
                    value: _density,
                    invalid: _density == null,
                    onChanged: (v) => setState(() => _density = v),
                    items: const [
                      SlimeRadioGroupItem(value: 'compact', label: Text('Compact')),
                      SlimeRadioGroupItem(value: 'comfy', label: Text('Comfortable')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DemoCaption(_density == null ? 'Please pick a density.' : 'Thanks!'),
                ],
              ),
              const SlimeRadioGroup<String>(
                value: 'b',
                onChanged: null,
                items: [
                  SlimeRadioGroupItem(value: 'a', label: Text('Disabled')),
                  SlimeRadioGroupItem(value: 'b', label: Text('Group')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
