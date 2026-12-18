import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo accordionDemo = Demo(
  name: 'Accordion',
  group: 'Display',
  description:
      'A stack of headings that each reveal a section of content. Panels spring open with an overshoot; '
      'the bottom edge trails the growth and wobbles into place.',
  builder: _build,
);

Widget _build(BuildContext context) {
  return const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(
        title: 'Single',
        description: 'One panel open at a time.',
        child: RubberAccordion(
          initialValue: {'accessible'},
          items: [
            RubberAccordionItem(
              value: 'accessible',
              title: Text('Is it accessible?'),
              content: Text(
                'Yes. Each header is a focusable button that reports its expanded state, '
                'and works with Tab, Enter and Space.',
              ),
            ),
            RubberAccordionItem(
              value: 'styled',
              title: Text('What is it made of?'),
              content: Text(
                'Holographic rubber: an iridescent gradient, a texture of your choice, a thick glassy lip '
                'and white specular streaks. Hover a panel and watch the sheen shift with your cursor.',
              ),
            ),
            RubberAccordionItem(
              value: 'animated',
              title: Text('Is it animated?'),
              content: Text(
                'Every panel is a ring of springs. It opens with an overshoot, its edge trails behind and '
                'wobbles into place, and you can grab an edge and stretch it. Pull too far and it snaps back.',
              ),
            ),
          ],
        ),
      ),
      DemoSection(
        title: 'Multiple',
        description: 'Any number of panels open at once.',
        child: RubberAccordion(
          type: RubberAccordionType.multiple,
          items: [
            RubberAccordionItem(
              value: 'shipping',
              title: Text('Shipping'),
              content: Text(
                'Rubber ships flat and springs back to shape on arrival.',
              ),
            ),
            RubberAccordionItem(
              value: 'returns',
              title: Text('Returns'),
              content: Text(
                'Return anything within 30 days, as long as it still bounces.',
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
