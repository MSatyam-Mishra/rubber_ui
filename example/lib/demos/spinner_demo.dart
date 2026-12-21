import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo spinnerDemo = Demo(
  name: 'Spinner',
  group: 'Display',
  description:
      'An indicator that shows something is loading: a spinning rubber band that thins as it stretches, '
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
            RubberSpinner(size: 16),
            RubberSpinner(size: 24),
            RubberSpinner(size: 36),
            RubberSpinner(size: 52, color: RubberColor.lime),
            RubberSpinner(size: 52, color: RubberColor.bubblegum),
          ],
        ),
      ),
      const DemoSection(
        title: 'Dots',
        child: DemoWrap(
          spacing: 26,
          children: [
            RubberSpinner(style: RubberSpinnerStyle.dots, size: 16),
            RubberSpinner(style: RubberSpinnerStyle.dots, size: 26),
            RubberSpinner(
              style: RubberSpinnerStyle.dots,
              size: 38,
              color: RubberColor.honey,
            ),
          ],
        ),
      ),
      DemoSection(
        title: 'In a button',
        child: DemoWrap(
          children: [
            RubberButton(
              loading: true,
              onPressed: () {},
              child: const Text('Please wait'),
            ),
            RubberButton(
              variant: RubberButtonVariant.secondary,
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
