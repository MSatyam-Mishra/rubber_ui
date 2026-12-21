import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo buttonGroupDemo = Demo(
  name: 'Button Group',
  group: 'Actions',
  description:
      'A container that fuses related buttons into one rubber bar. Segments are separated by pressed-in '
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

  Widget _ghost(
    String label, {
    Widget? leading,
    RubberButtonSize size = RubberButtonSize.md,
  }) => RubberButton(
    variant: RubberButtonVariant.ghost,
    size: size,
    leading: leading,
    onPressed: () => _did(label),
    child: Text(label),
  );

  Widget _icon(RubberIcons icon, String label) => RubberButton.icon(
    variant: RubberButtonVariant.ghost,
    icon: RubberIcon(icon),
    semanticLabel: label,
    onPressed: () => _did(label),
  );

  Widget _menu(
    MenuController controller,
    List<(String, RubberIcons)> options,
    ValueChanged<String> onPick,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, icon) in options)
          RubberButton(
            variant: RubberButtonVariant.ghost,
            size: RubberButtonSize.sm,
            expand: true,
            leading: RubberIcon(icon),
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
    final theme = RubberTheme.of(context);
    final type = theme.typography;

    final toolbar = RubberButtonGroup(
      semanticLabel: 'Message actions',
      children: [
        RubberButtonGroup(children: [_icon(RubberIcons.arrowLeft, 'Go back')]),
        RubberButtonGroup(
          children: [
            _ghost('Archive', leading: const RubberIcon(RubberIcons.inbox)),
            _ghost(
              'Report',
              leading: const RubberIcon(RubberIcons.triangleAlert),
            ),
          ],
        ),
        RubberButtonGroup(
          children: [
            _ghost('Snooze', leading: const RubberIcon(RubberIcons.clock)),
            RubberPopover(
              controller: _more,
              width: 220,
              padding: const EdgeInsets.all(6),
              align: RubberAlign.end,
              builder: (context, controller) => RubberButton.icon(
                variant: RubberButtonVariant.ghost,
                icon: const RubberIcon(RubberIcons.moreHorizontal),
                semanticLabel: 'More options',
                onPressed: controller.toggle,
              ),
              content: _menu(_more, const [
                ('Mark as read', RubberIcons.mail),
                ('Add to calendar', RubberIcons.calendar),
                ('Add to list', RubberIcons.layers),
                ('Move to trash', RubberIcons.trash),
              ], _did),
            ),
          ],
        ),
      ],
    );

    Widget sized(RubberButtonSize size) => RubberButtonGroup(
      children: [
        _ghost('Small', size: size),
        _ghost('Button', size: size),
        _ghost('Group', size: size),
        RubberButton(
          variant: RubberButtonVariant.ghost,
          size: size,
          semanticLabel: 'Add',
          onPressed: () => _did('Add'),
          child: const RubberIcon(RubberIcons.plus),
        ),
      ],
    );

    final split = RubberButtonGroup(
      children: [
        RubberButton(
          variant: RubberButtonVariant.ghost,
          leading: const RubberIcon(RubberIcons.bell),
          onPressed: () => _did('Follow ($_followMode)'),
          child: const Text('Follow'),
        ),
        RubberPopover(
          controller: _follow,
          width: 230,
          padding: const EdgeInsets.all(6),
          align: RubberAlign.end,
          builder: (context, controller) => RubberButton.icon(
            variant: RubberButtonVariant.ghost,
            icon: const RubberIcon(RubberIcons.chevronDown),
            semanticLabel: 'Follow options',
            onPressed: controller.toggle,
          ),
          content: _menu(
            _follow,
            const [
              ('All activity', RubberIcons.bell),
              ('Releases only', RubberIcons.sparkles),
              ('Mentions only', RubberIcons.user),
              ('Mute', RubberIcons.eyeOff),
            ],
            (mode) {
              setState(() => _followMode = mode);
              _did('Follow mode: $mode');
            },
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Toolbar',
          description: 'Nested groups make separate bars with a gap; the last segment opens a popover.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: toolbar,
              ),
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
              sized(RubberButtonSize.sm),
              const SizedBox(height: 14),
              sized(RubberButtonSize.md),
              const SizedBox(height: 14),
              sized(RubberButtonSize.lg),
            ],
          ),
        ),
        DemoSection(
          title: 'Vertical, with a text segment',
          child: DemoWrap(
            spacing: 24,
            children: [
              RubberButtonGroup(
                orientation: Axis.vertical,
                children: [
                  RubberButton.icon(
                    variant: RubberButtonVariant.ghost,
                    icon: const RubberIcon(RubberIcons.plus),
                    semanticLabel: 'Increase',
                    onPressed: () => setState(() => _count++),
                  ),
                  RubberButton.icon(
                    variant: RubberButtonVariant.ghost,
                    icon: const RubberIcon(RubberIcons.minus),
                    semanticLabel: 'Decrease',
                    onPressed: _count > 0
                        ? () => setState(() => _count--)
                        : null,
                  ),
                ],
              ),
              RubberButtonGroup(
                orientation: Axis.vertical,
                children: [
                  _ghost('Inbox', leading: const RubberIcon(RubberIcons.inbox)),
                  _ghost('Drafts', leading: const RubberIcon(RubberIcons.file)),
                  _ghost('Sent', leading: const RubberIcon(RubberIcons.share)),
                ],
              ),
              RubberButtonGroup(
                children: [
                  RubberButton.icon(
                    variant: RubberButtonVariant.ghost,
                    icon: const RubberIcon(RubberIcons.minus),
                    semanticLabel: 'Fewer',
                    onPressed: _count > 0
                        ? () => setState(() => _count--)
                        : null,
                  ),
                  RubberButtonGroupText(
                    child: SizedBox(
                      width: 58,
                      child: Text(
                        '$_count ducks',
                        textAlign: TextAlign.center,
                        style: type.small,
                      ),
                    ),
                  ),
                  RubberButton.icon(
                    variant: RubberButtonVariant.ghost,
                    icon: const RubberIcon(RubberIcons.plus),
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
                  RubberButtonGroup(
                    children: [
                      const RubberButtonGroupText(child: Text('https://')),
                      const Expanded(
                        child: RubberInput(placeholder: 'rubber.ui/docs'),
                      ),
                      _ghost(
                        'Go',
                        leading: const RubberIcon(RubberIcons.arrowRight),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  RubberButtonGroup(
                    children: [
                      const Expanded(
                        child: RubberInput(
                          placeholder: 'Search components...',
                          leading: RubberIcon(RubberIcons.search),
                        ),
                      ),
                      _icon(RubberIcons.filter, 'Filter'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
