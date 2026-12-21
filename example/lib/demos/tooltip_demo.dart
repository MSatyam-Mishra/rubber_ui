import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo tooltipDemo = Demo(
  name: 'Tooltip',
  group: 'Overlays',
  description:
      'A small bubble of inverse rubber that explains an element when it is hovered, focused with the '
      'keyboard or long-pressed. It grows out of its trigger, overshoots and wobbles into place, and once one is '
      'open the next one pops instantly.',
  builder: _build,
);

Widget _build(BuildContext context) {
  final theme = RubberTheme.of(context);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(
        title: 'Default',
        description: 'Rest the pointer on the button for half a second.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: RubberTooltip(
            message: 'Add to library',
            child: RubberButton(
              variant: RubberButtonVariant.outline,
              leading: const RubberIcon(RubberIcons.plus),
              onPressed: () {},
              child: const Text('Hover me'),
            ),
          ),
        ),
      ),
      DemoSection(
        title: 'Sides',
        description:
            'Each bubble prefers a side and flips when there is no room. Slide across the row: after the '
            'first one, the next bubbles pop without waiting.',
        child: DemoWrap(
          children: [
            for (final (side, icon) in const [
              (RubberSide.top, RubberIcons.arrowUp),
              (RubberSide.right, RubberIcons.arrowRight),
              (RubberSide.bottom, RubberIcons.arrowDown),
              (RubberSide.left, RubberIcons.arrowLeft),
            ])
              RubberTooltip(
                side: side,
                message: 'Popping out of the ${side.name}',
                child: RubberButton.icon(
                  icon: RubberIcon(icon),
                  semanticLabel: 'Tooltip on the ${side.name}',
                  onPressed: () {},
                ),
              ),
          ],
        ),
      ),
      DemoSection(
        title: 'Toolbar',
        description: 'Press Tab to move through the buttons: keyboard focus opens the bubbles too.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: RubberBody(
            color: theme.surface,
            interactive: false,
            elevation: 0.8,
            padding: const EdgeInsets.all(5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (icon, label, keys) in const [
                  (RubberIcons.bold, 'Bold', ['Ctrl', 'B']),
                  (RubberIcons.italic, 'Italic', ['Ctrl', 'I']),
                  (RubberIcons.underline, 'Underline', ['Ctrl', 'U']),
                  (RubberIcons.link, 'Insert link', ['Ctrl', 'K']),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: RubberTooltip(
                      message: '$label (${keys.join('+')})',
                      content: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label),
                          const SizedBox(width: 10),
                          RubberKbdGroup.keys(keys),
                        ],
                      ),
                      child: RubberButton.icon(
                        variant: RubberButtonVariant.ghost,
                        icon: RubberIcon(icon),
                        semanticLabel: label,
                        onPressed: () {},
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      DemoSection(
        title: 'With a keyboard shortcut',
        child: Align(
          alignment: Alignment.centerLeft,
          child: RubberTooltip(
            message: 'Save changes (Ctrl+S)',
            content: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Save changes'),
                const SizedBox(width: 10),
                RubberKbdGroup.keys(const ['Ctrl', 'S']),
              ],
            ),
            child: RubberButton(
              leading: const RubberIcon(RubberIcons.download),
              onPressed: () {},
              child: const Text('Save'),
            ),
          ),
        ),
      ),
      DemoSection(
        title: 'Disabled button',
        description:
            'A tooltip can still explain why a control is unavailable.',
        child: const Align(
          alignment: Alignment.centerLeft,
          child: RubberTooltip(
            message: 'You need editor rights to publish',
            child: RubberButton(onPressed: null, child: Text('Publish')),
          ),
        ),
      ),
      DemoSection(
        title: 'Rich content',
        description: 'Long text wraps inside a maximum width.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: RubberTooltip(
            side: RubberSide.right,
            maxWidth: 230,
            message: 'Rubber bubbles: they squash when you poke them and wobble back.',
            content: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RubberIcon(RubberIcons.sparkles),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Rubber bubbles: they squash when you poke them and wobble back.',
                  ),
                ),
              ],
            ),
            child: RubberButton.icon(
              icon: const RubberIcon(RubberIcons.info),
              semanticLabel: 'About tooltips',
              onPressed: () {},
            ),
          ),
        ),
      ),
    ],
  );
}
