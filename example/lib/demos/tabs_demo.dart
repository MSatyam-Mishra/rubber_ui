import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo tabsDemo = Demo(
  name: 'Tabs',
  group: 'Navigation',
  description: 'A set of layered sections of content, displayed one at a time. One rubber blob slides to the '
      'active tab like goo, and the content settles in with a small rubber squash. Arrow keys, Home and End work.',
  builder: _build,
);

Widget _build(BuildContext context) => const _TabsDemo();

class _TabsDemo extends StatefulWidget {
  const _TabsDemo();

  @override
  State<_TabsDemo> createState() => _TabsDemoState();
}

class _TabsDemoState extends State<_TabsDemo> {
  final TextEditingController _name = TextEditingController(text: 'Pedro Duarte');
  final TextEditingController _username = TextEditingController(text: '@peduarte');
  String _report = 'overview';
  String? _saved;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  static String _clock() {
    final t = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final type = theme.typography;

    Widget card({required String title, required String description, required List<Widget> fields, required String action}) {
      return SlimeBody(
        color: theme.surface,
        squishiness: 0.3,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: type.large),
            const SizedBox(height: 4),
            Text(description, style: type.muted.copyWith(fontSize: 13.5)),
            const SizedBox(height: 18),
            SlimeFieldGroup(spacing: 16, children: fields),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: SlimeButton(
                onPressed: () => setState(() => _saved = '$action at ${_clock()}'),
                child: Text(action),
              ),
            ),
          ],
        ),
      );
    }

    final accountTabs = SlimeTabs<String>(
      expand: true,
      items: [
        SlimeTabsItem(
          value: 'account',
          label: const Text('Account'),
          content: card(
            title: 'Account',
            description: "Make changes to your account here. Click save when you're done.",
            action: 'Save changes',
            fields: [
              SlimeField(label: const Text('Name'), child: SlimeInput(controller: _name)),
              SlimeField(label: const Text('Username'), child: SlimeInput(controller: _username)),
            ],
          ),
        ),
        SlimeTabsItem(
          value: 'password',
          label: const Text('Password'),
          content: card(
            title: 'Password',
            description: "Change your password here. After saving, you'll be logged out.",
            action: 'Save password',
            fields: const [
              SlimeField(label: Text('Current password'), child: SlimeInput(obscureText: true)),
              SlimeField(label: Text('New password'), child: SlimeInput(obscureText: true)),
            ],
          ),
        ),
      ],
    );

    Widget panel(String title, String body, SlimeIcons icon) => SlimeBody(
          color: theme.surface,
          squishiness: 0.3,
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeIcon(icon, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: type.large),
                    const SizedBox(height: 4),
                    Text(body, style: type.muted.copyWith(fontSize: 13.5)),
                  ],
                ),
              ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Account and password',
          description: 'Tabs that stretch to their width, each holding a card with a small form.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  accountTabs,
                  if (_saved != null) ...[const SizedBox(height: 12), DemoCaption(_saved!)],
                ],
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'With icons',
          child: SlimeTabs<String>(
            items: [
              SlimeTabsItem(
                value: 'preview',
                icon: const SlimeIcon(SlimeIcons.eye),
                label: const Text('Preview'),
                content: panel('Preview', 'See the component exactly as your users will.', SlimeIcons.eye),
              ),
              SlimeTabsItem(
                value: 'code',
                icon: const SlimeIcon(SlimeIcons.terminal),
                label: const Text('Code'),
                content: panel('Code', 'Copy the snippet and drop it into your app.', SlimeIcons.terminal),
              ),
              SlimeTabsItem(
                value: 'settings',
                icon: const SlimeIcon(SlimeIcons.settings),
                label: const Text('Settings'),
                content: panel('Settings', 'Tune the wobble, the texture and the finish.', SlimeIcons.settings),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Line variant, controlled, disabled tab',
          description: 'A short rubber bar rides along a groove under the active tab. "Billing" is disabled.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeTabs<String>(
                variant: SlimeTabsVariant.line,
                value: _report,
                onChanged: (v) => setState(() => _report = v),
                items: [
                  SlimeTabsItem(
                    value: 'overview',
                    label: const Text('Overview'),
                    content: panel('Overview', 'Total revenue \$45,231.89, up 20.1% from last month.', SlimeIcons.chart),
                  ),
                  SlimeTabsItem(
                    value: 'analytics',
                    label: const Text('Analytics'),
                    content: panel('Analytics', '2,350 new subscribers this week.', SlimeIcons.layers),
                  ),
                  SlimeTabsItem(
                    value: 'reports',
                    label: const Text('Reports'),
                    content: panel('Reports', 'Three reports are ready to download.', SlimeIcons.file),
                  ),
                  const SlimeTabsItem(value: 'billing', label: Text('Billing'), enabled: false, content: SizedBox()),
                ],
              ),
              const SizedBox(height: 12),
              DemoCaption('Active tab: $_report'),
            ],
          ),
        ),
      ],
    );
  }
}
