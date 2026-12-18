import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import '../settings.dart';
import '../widgets/api_reference.dart';
import '../widgets/code_block.dart';
import '../widgets/doc_text.dart';
import '../widgets/doc_widgets.dart';

class PhysicsPage extends StatelessWidget {
  const PhysicsPage({super.key});

  static const List<DocSectionRef> sections = [
    DocSectionRef('soft-bodies', 'Soft bodies'),
    DocSectionRef('wobble', 'Wobble presets'),
    DocSectionRef('controller', 'Poking from code'),
    DocSectionRef('indicator', 'The goo indicator'),
    DocSectionRef('reduce-motion', 'Calmer motion'),
    DocSectionRef('api', 'API reference'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DocHeader(
          eyebrow: 'Foundations',
          title: 'Physics & motion',
          lead:
              'Every surface is simulated: a ring of springs around its outline plus a squash and stretch '
              'spring. Nothing is a canned animation, so the rubber reacts to exactly how you touch it.',
        ),
        const DocHeading(id: 'soft-bodies', title: 'Soft bodies'),
        const Prose(
          '- **Idle:** a gentle wobble while the theme is `alive`.\n'
          '- **Hover:** the surface wiggles as the cursor arrives, its edge leans toward the cursor and the '
          'holographic sheen shifts.\n'
          '- **Press:** the surface squashes.\n'
          '- **Drag past an edge:** the rubber stretches after the pointer and snaps back when you let go.\n'
          '- **Resize:** far edges trail behind and wobble into place.',
        ),
        const Prose('`RubberBody` is the surface every component is built from. Use it for your own shapes:'),
        const CodeBlock(
          'RubberBody(\n'
          '  color: RubberColor.bubblegum,\n'
          '  borderRadius: 24,\n'
          '  padding: const EdgeInsets.all(20),\n'
          '  child: const Text(\'Squish me\'),\n'
          ')\n'
          '\n'
          '// A pressable surface with focus and keyboard support:\n'
          'RubberPressable(onPressed: () {}, child: const Text(\'Press me\'))',
        ),
        const DocHeading(
          id: 'wobble',
          title: 'Wobble presets',
          intro:
              'Three tunings of the same springs. Hover and drag each one. The preset you pick here is used by '
              'the whole site.',
        ),
        const _WobbleRow(),
        const Gap(16),
        const CodeBlock(
          'RubberThemeData.light(wobble: RubberWobble.jelly)\n'
          '\n'
          '// Or tune the springs yourself:\n'
          'RubberWobble.rubber.copyWith(stiffness: 180, damping: 3.2, stretch: 1.3, idle: 1.0)',
        ),
        const DocHeading(
          id: 'controller',
          title: 'Poking from code',
          intro: 'Give a surface a RubberController to jiggle, splat or poke it, e.g. to draw attention to it.',
        ),
        const _ControllerDemo(),
        const Gap(16),
        const CodeBlock(
          'final controller = RubberController();\n'
          '\n'
          'RubberBody(controller: controller, child: ...);\n'
          '\n'
          'controller.jiggle();                     // a wobble\n'
          'controller.splat(0.8);                   // squash flat and bounce back\n'
          'controller.poke(const Offset(20, 10));   // a dent where you point',
        ),
        const DocHeading(
          id: 'indicator',
          title: 'The goo indicator',
          intro:
              'RubberIndicator draws one blob behind the active RubberIndicatorTarget and slides it to the next '
              'one, stretching as it goes. Tabs, toggle groups, menus, the sidebar and this table of contents use it.',
        ),
        const _IndicatorDemo(),
        const Gap(16),
        const CodeBlock(
          'RubberIndicator(\n'
          '  active: selected,\n'
          '  child: Row(\n'
          '    children: [\n'
          '      for (final id in ids)\n'
          '        RubberIndicatorTarget(id: id, child: Text(id)),\n'
          '    ],\n'
          '  ),\n'
          ')',
        ),
        const DocHeading(id: 'reduce-motion', title: 'Calmer motion'),
        const Prose(
          'Set `alive: false` on the theme to stop the idle wobble (the rubber still reacts to the pointer), and '
          'use `RubberWobble.firm` for short, tight springs. Turn off **Idle wobble** in the customize popover '
          'in the top bar to try it.',
        ),
        const ApiReference(files: ['rubber_physics.dart', 'rubber_body.dart', 'rubber_indicator.dart']),
      ],
    );
  }
}

class _WobbleRow extends StatelessWidget {
  const _WobbleRow();

  static const List<RubberColor> _colors = [RubberColor.ocean, RubberColor.holo, RubberColor.bubblegum];

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final scope = DocsSettingsScope.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        for (var i = 0; i < wobbleChoices.length; i++)
          SizedBox(
            width: 200,
            height: 130,
            child: Semantics(
              button: true,
              selected: scope.settings.wobble == i,
              label: 'Use ${wobbleChoices[i].name}',
              child: GestureDetector(
                onTap: () => scope.update((s) => s.copyWith(wobble: i)),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: RubberBody(
                    wobble: wobbleChoices[i].wobble,
                    color: _colors[i],
                    padding: const EdgeInsets.all(14),
                    child: Stack(
                      children: [
                        if (scope.settings.wobble == i)
                          Align(
                            alignment: Alignment.topRight,
                            child: RubberIcon(RubberIcons.circleCheck, size: 18, color: _colors[i].on),
                          ),
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(wobbleChoices[i].name, style: theme.typography.large.copyWith(color: _colors[i].on)),
                              Text(wobbleChoices[i].code, style: monoStyle(theme, size: 11.5, color: _colors[i].on)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ControllerDemo extends StatefulWidget {
  const _ControllerDemo();

  @override
  State<_ControllerDemo> createState() => _ControllerDemoState();
}

class _ControllerDemoState extends State<_ControllerDemo> {
  final RubberController _controller = RubberController();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Wrap(
      spacing: 24,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 160,
          height: 110,
          child: RubberBody(
            controller: _controller,
            color: RubberColor.lime,
            child: Center(
              child: Text('Target', style: theme.typography.large.copyWith(color: RubberColor.lime.on)),
            ),
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            RubberButton(
              variant: RubberButtonVariant.secondary,
              onPressed: () => _controller.jiggle(),
              child: const Text('jiggle()'),
            ),
            RubberButton(
              variant: RubberButtonVariant.secondary,
              onPressed: () => _controller.splat(),
              child: const Text('splat()'),
            ),
            RubberButton(
              variant: RubberButtonVariant.secondary,
              onPressed: () => _controller.poke(const Offset(30, 20)),
              child: const Text('poke()'),
            ),
          ],
        ),
      ],
    );
  }
}

class _IndicatorDemo extends StatefulWidget {
  const _IndicatorDemo();

  @override
  State<_IndicatorDemo> createState() => _IndicatorDemoState();
}

class _IndicatorDemoState extends State<_IndicatorDemo> {
  static const _items = ['Inbox', 'Starred', 'Snoozed', 'Sent', 'Drafts'];
  String _active = 'Inbox';

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberIndicator(
      active: _active,
      color: theme.primary,
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final item in _items)
            RubberIndicatorTarget(
              id: item,
              child: GestureDetector(
                onTap: () => setState(() => _active = item),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    child: Text(
                      item,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: item == _active ? theme.primary.on : theme.foreground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
