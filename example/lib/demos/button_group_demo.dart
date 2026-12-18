import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo buttonGroupDemo = Demo(
  name: 'Button Group',
  group: 'Actions',
  description: 'A container that fuses related buttons into one rubber bar. Segments are separated by pressed-in '
      'grooves, light up on hover and squash on press, and the whole bar dimples where you push it.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ButtonGroupDemo();

class _ButtonGroupDemo extends StatefulWidget {
  const _ButtonGroupDemo();

  @override
  State<_ButtonGroupDemo> createState() => _ButtonGroupDemoState();
}

class _ButtonGroupDemoState extends State<_ButtonGroupDemo> {
  String _last = 'Nothing yet';
  int _count = 3;
  String _followMode = 'All activity';
  final MenuController _more = MenuController();
  final MenuController _follow = MenuController();

  void _did(String what) => setState(() => _last = what);

  Widget _ghost(String label, {Widget? leading, SlimeButtonSize size = SlimeButtonSize.md}) => SlimeButton(
        variant: SlimeButtonVariant.ghost,
        size: size,
        leading: leading,
        onPressed: () => _did(label),
        child: Text(label),
      );

  Widget _icon(SlimeIcons icon, String label) => SlimeButton.icon(
        variant: SlimeButtonVariant.ghost,
        icon: SlimeIcon(icon),
        semanticLabel: label,
        onPressed: () => _did(label),
      );

  Widget _menu(MenuController controller, List<(String, SlimeIcons)> options, ValueChanged<String> onPick) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, icon) in options)
          SlimeButton(
            variant: SlimeButtonVariant.ghost,
            size: SlimeButtonSize.sm,
            expand: true,
            leading: SlimeIcon(icon),
            onPressed: () {
              controller.close();
              onPick(label);
            },
            child: Align(alignment: Alignment.centerLeft, child: Text(label)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final type = theme.typography;

    final toolbar = SlimeButtonGroup(
      semanticLabel: 'Message actions',
      children: [
        SlimeButtonGroup(children: [_icon(SlimeIcons.arrowLeft, 'Go back')]),
        SlimeButtonGroup(children: [
          _ghost('Archive', leading: const SlimeIcon(SlimeIcons.inbox)),
          _ghost('Report', leading: const SlimeIcon(SlimeIcons.triangleAlert)),
        ]),
        SlimeButtonGroup(children: [
          _ghost('Snooze', leading: const SlimeIcon(SlimeIcons.clock)),
          SlimePopover(
            controller: _more,
            width: 220,
            padding: const EdgeInsets.all(6),
            align: SlimeAlign.end,
            builder: (context, controller) => SlimeButton.icon(
              variant: SlimeButtonVariant.ghost,
              icon: const SlimeIcon(SlimeIcons.moreHorizontal),
              semanticLabel: 'More options',
              onPressed: controller.toggle,
            ),
            content: _menu(_more, const [
              ('Mark as read', SlimeIcons.mail),
              ('Add to calendar', SlimeIcons.calendar),
              ('Add to list', SlimeIcons.layers),
              ('Move to trash', SlimeIcons.trash),
            ], _did),
          ),
        ]),
      ],
    );

    Widget sized(SlimeButtonSize size) => SlimeButtonGroup(children: [
          _ghost('Small', size: size),
          _ghost('Button', size: size),
          _ghost('Group', size: size),
          SlimeButton(
            variant: SlimeButtonVariant.ghost,
            size: size,
            semanticLabel: 'Add',
            onPressed: () => _did('Add'),
            child: const SlimeIcon(SlimeIcons.plus),
          ),
        ]);

    final split = SlimeButtonGroup(children: [
      SlimeButton(
        variant: SlimeButtonVariant.ghost,
        leading: const SlimeIcon(SlimeIcons.bell),
        onPressed: () => _did('Follow ($_followMode)'),
        child: const Text('Follow'),
      ),
      SlimePopover(
        controller: _follow,
        width: 230,
        padding: const EdgeInsets.all(6),
        align: SlimeAlign.end,
        builder: (context, controller) => SlimeButton.icon(
          variant: SlimeButtonVariant.ghost,
          icon: const SlimeIcon(SlimeIcons.chevronDown),
          semanticLabel: 'Follow options',
          onPressed: controller.toggle,
        ),
        content: _menu(_follow, const [
          ('All activity', SlimeIcons.bell),
          ('Releases only', SlimeIcons.sparkles),
          ('Mentions only', SlimeIcons.user),
          ('Mute', SlimeIcons.eyeOff),
        ], (mode) {
          setState(() => _followMode = mode);
          _did('Follow mode: $mode');
        }),
      ),
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Toolbar',
          description: 'Nested groups make separate bars with a gap; the last segment opens a popover.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: toolbar),
              const SizedBox(height: 12),
              DemoCaption('Last action: $_last'),
            ],
          ),
        ),
        DemoSection(
          title: 'Sizes',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              sized(SlimeButtonSize.sm),
              const SizedBox(height: 14),
              sized(SlimeButtonSize.md),
              const SizedBox(height: 14),
              sized(SlimeButtonSize.lg),
            ],
          ),
        ),
        DemoSection(
          title: 'Vertical, with a text segment',
          child: DemoWrap(
            spacing: 24,
            children: [
              SlimeButtonGroup(
                orientation: Axis.vertical,
                children: [
                  SlimeButton.icon(
                    variant: SlimeButtonVariant.ghost,
                    icon: const SlimeIcon(SlimeIcons.plus),
                    semanticLabel: 'Increase',
                    onPressed: () => setState(() => _count++),
                  ),
                  SlimeButton.icon(
                    variant: SlimeButtonVariant.ghost,
                    icon: const SlimeIcon(SlimeIcons.minus),
                    semanticLabel: 'Decrease',
                    onPressed: _count > 0 ? () => setState(() => _count--) : null,
                  ),
                ],
              ),
              SlimeButtonGroup(
                orientation: Axis.vertical,
                children: [
                  _ghost('Inbox', leading: const SlimeIcon(SlimeIcons.inbox)),
                  _ghost('Drafts', leading: const SlimeIcon(SlimeIcons.file)),
                  _ghost('Sent', leading: const SlimeIcon(SlimeIcons.share)),
                ],
              ),
              SlimeButtonGroup(
                children: [
                  SlimeButton.icon(
                    variant: SlimeButtonVariant.ghost,
                    icon: const SlimeIcon(SlimeIcons.minus),
                    semanticLabel: 'Fewer',
                    onPressed: _count > 0 ? () => setState(() => _count--) : null,
                  ),
                  SlimeButtonGroupText(
                    child: SizedBox(
                      width: 58,
                      child: Text('$_count ducks', textAlign: TextAlign.center, style: type.small),
                    ),
                  ),
                  SlimeButton.icon(
                    variant: SlimeButtonVariant.ghost,
                    icon: const SlimeIcon(SlimeIcons.plus),
                    semanticLabel: 'More',
                    onPressed: () => setState(() => _count++),
                  ),
                ],
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Split button',
          description: 'The chevron half opens a popover of options for the main action.',
          child: Align(alignment: Alignment.centerLeft, child: split),
        ),
        DemoSection(
          title: 'With an input',
          description: 'Text segments and inputs fuse into the same bar.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SlimeButtonGroup(children: [
                    const SlimeButtonGroupText(child: Text('https://')),
                    const Expanded(child: SlimeInput(placeholder: 'slime.ui/docs')),
                    _ghost('Go', leading: const SlimeIcon(SlimeIcons.arrowRight)),
                  ]),
                  const SizedBox(height: 14),
                  SlimeButtonGroup(children: [
                    const Expanded(
                      child: SlimeInput(placeholder: 'Search components...', leading: SlimeIcon(SlimeIcons.search)),
                    ),
                    _icon(SlimeIcons.filter, 'Filter'),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
