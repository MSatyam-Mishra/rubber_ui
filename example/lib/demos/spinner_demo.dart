import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo spinnerDemo = Demo(
  name: 'Spinner',
  group: 'Display',
  description: 'An indicator that shows something is loading: a spinning rubber band that thins as it stretches, '
      'or three rubber balls that squash when they land.',
  builder: _build,
);

Widget _build(BuildContext context) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DemoSection(
        title: 'Ring',
        child: DemoWrap(
          spacing: 26,
          children: [
            SlimeSpinner(size: 16),
            SlimeSpinner(size: 24),
            SlimeSpinner(size: 36),
            SlimeSpinner(size: 52, color: SlimeColor.lime),
            SlimeSpinner(size: 52, color: SlimeColor.bubblegum),
          ],
        ),
      ),
      const DemoSection(
        title: 'Dots',
        child: DemoWrap(
          spacing: 26,
          children: [
            SlimeSpinner(style: SlimeSpinnerStyle.dots, size: 16),
            SlimeSpinner(style: SlimeSpinnerStyle.dots, size: 26),
            SlimeSpinner(style: SlimeSpinnerStyle.dots, size: 38, color: SlimeColor.honey),
          ],
        ),
      ),
      DemoSection(
        title: 'In a button',
        child: DemoWrap(
          children: [
            SlimeButton(loading: true, onPressed: () {}, child: const Text('Please wait')),
            SlimeButton(
              variant: SlimeButtonVariant.secondary,
              loading: true,
              onPressed: () {},
              child: const Text('Uploading'),
            ),
          ],
        ),
      ),
    ],
  );
}
