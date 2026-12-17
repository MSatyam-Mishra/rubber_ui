import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo alertDemo = Demo(
  name: 'Alert',
  group: 'Display',
  description: 'Displays a callout for user attention. Lands with a squash when it appears; press and drag one past '
      'its edge to stretch it.',
  builder: _build,
);

Widget _build(BuildContext context) => const _AlertDemo();

class _AlertDemo extends StatefulWidget {
  const _AlertDemo();

  @override
  State<_AlertDemo> createState() => _AlertDemoState();
}

class _AlertDemoState extends State<_AlertDemo> {
  int _generation = 0;

  @override
  Widget build(BuildContext context) {
    return DemoSection(
      title: 'Variants',
      child: Column(
        key: ValueKey(_generation),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SlimeAlert(
            title: Text('Heads up!'),
            description: Text('Every surface is a soft body. Press one and drag past its edge to stretch it.'),
          ),
          const SizedBox(height: 14),
          const SlimeAlert(
            variant: SlimeAlertVariant.info,
            title: Text('New version available'),
            description: Text('Slime UI now ships all 59 components.'),
          ),
          const SizedBox(height: 14),
          const SlimeAlert(
            variant: SlimeAlertVariant.success,
            title: Text('Changes saved'),
            description: Text('Everything bounced safely into place.'),
          ),
          const SizedBox(height: 14),
          const SlimeAlert(
            variant: SlimeAlertVariant.warning,
            title: Text('Low elasticity'),
            description: Text('This rubber has been stretched 3 times today. Give it a rest.'),
          ),
          const SizedBox(height: 14),
          SlimeAlert(
            variant: SlimeAlertVariant.destructive,
            title: const Text('Session expired'),
            description: const Text('Your session has expired. Please log in again.'),
            action: SlimeButton(
              size: SlimeButtonSize.sm,
              variant: SlimeButtonVariant.secondary,
              onPressed: () {},
              child: const Text('Log in'),
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: SlimeButton(
              variant: SlimeButtonVariant.outline,
              leading: const SlimeIcon(SlimeIcons.refresh),
              onPressed: () => setState(() => _generation++),
              child: const Text('Replay entrance'),
            ),
          ),
        ],
      ),
    );
  }
}
