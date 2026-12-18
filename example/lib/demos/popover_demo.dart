import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo popoverDemo = Demo(
  name: 'Popover',
  group: 'Overlays',
  description:
      'Displays rich content in a portal, triggered by a button. The panel grows out of its trigger, '
      'overshoots and wobbles; it closes on outside tap or Escape.',
  builder: _build,
);

Widget _build(BuildContext context) {
  final type = RubberTheme.of(context).typography;
  Widget field(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        SizedBox(width: 90, child: RubberLabel(label)),
        Expanded(
          child: RubberInput(controller: TextEditingController(text: value)),
        ),
      ],
    ),
  );
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(
        title: 'Dimensions form',
        child: Align(
          alignment: Alignment.centerLeft,
          child: RubberPopover(
            align: RubberAlign.start,
            width: 330,
            builder: (context, controller) => RubberButton(
              variant: RubberButtonVariant.outline,
              onPressed: controller.toggle,
              child: const Text('Open popover'),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Dimensions', style: type.large),
                const SizedBox(height: 4),
                Text(
                  'Set the dimensions for the layer.',
                  style: type.muted.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 6),
                field('Width', '100%'),
                field('Max. width', '300px'),
                field('Height', '25px'),
              ],
            ),
          ),
        ),
      ),
      DemoSection(
        title: 'Sides',
        description:
            'Panels flip to the other side when there is not enough room.',
        child: DemoWrap(
          children: [
            for (final side in RubberSide.values)
              RubberPopover(
                side: side,
                width: 210,
                builder: (context, controller) => RubberButton(
                  variant: RubberButtonVariant.secondary,
                  onPressed: controller.toggle,
                  child: Text(side.name),
                ),
                content: Text(
                  'Popping out of the ${side.name} side.',
                  style: type.body,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
