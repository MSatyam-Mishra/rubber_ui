import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo toggleGroupDemo = Demo(
  name: 'Toggle Group',
  group: 'Actions',
  description:
      'A set of two-state buttons moulded into one rubber bar. With a single choice the highlight is one '
      'blob of rubber that slides from item to item like goo; with several, each item pops its own rubber in '
      'and out. Arrow keys move between items.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ToggleGroupDemo();

class _ToggleGroupDemo extends StatefulWidget {
  const _ToggleGroupDemo();

  @override
  State<_ToggleGroupDemo> createState() => _ToggleGroupDemoState();
}

class _ToggleGroupDemoState extends State<_ToggleGroupDemo> {
  Set<TextAlign> _align = {TextAlign.left};
  Set<String> _style = {'bold'};
  final List<Set<String>> _sizes = [
    {'b'},
    {'i'},
    {'u'},
  ];
  Set<String> _range = {'week'};
  Set<String> _view = {'list'};

  static const _alignItems = [
    SlimeToggleGroupItem(value: TextAlign.left, icon: SlimeIcon(SlimeIcons.alignLeft), semanticLabel: 'Align left'),
    SlimeToggleGroupItem(
      value: TextAlign.center,
      icon: SlimeIcon(SlimeIcons.alignCenter),
      semanticLabel: 'Align center',
    ),
    SlimeToggleGroupItem(value: TextAlign.right, icon: SlimeIcon(SlimeIcons.alignRight), semanticLabel: 'Align right'),
  ];

  static const _styleItems = [
    SlimeToggleGroupItem(value: 'bold', icon: SlimeIcon(SlimeIcons.bold), semanticLabel: 'Bold'),
    SlimeToggleGroupItem(value: 'italic', icon: SlimeIcon(SlimeIcons.italic), semanticLabel: 'Italic'),
    SlimeToggleGroupItem(value: 'underline', icon: SlimeIcon(SlimeIcons.underline), semanticLabel: 'Underline'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final preview = theme.typography.body.copyWith(fontSize: 15);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Text alignment (single)',
          description: 'One blob slides between the choices. Tap the chosen one again to clear it.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeToggleGroup<TextAlign>(
                semanticLabel: 'Text alignment',
                items: _alignItems,
                value: _align,
                onChanged: (v) => setState(() => _align = v),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: 360,
                child: Text(
                  'Rubber text that lines up wherever you tell it to. Try each alignment and watch the blob '
                  'squish across.',
                  textAlign: _align.isEmpty ? TextAlign.left : _align.first,
                  style: preview.copyWith(color: theme.mutedForeground),
                ),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Text style (multiple)',
          description: 'Each item pops on and off on its own.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeToggleGroup<String>(
                semanticLabel: 'Text style',
                type: SlimeToggleGroupType.multiple,
                items: _styleItems,
                value: _style,
                onChanged: (v) => setState(() => _style = v),
              ),
              const SizedBox(height: 14),
              Text(
                'Bouncy, bendy, stretchy text.',
                style: preview.copyWith(
                  fontWeight: _style.contains('bold') ? FontWeight.w800 : FontWeight.w400,
                  fontStyle: _style.contains('italic') ? FontStyle.italic : FontStyle.normal,
                  decoration: _style.contains('underline') ? TextDecoration.underline : TextDecoration.none,
                  decorationColor: theme.foreground,
                ),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Sizes',
          child: DemoWrap(
            spacing: 18,
            children: [
              for (var i = 0; i < 3; i++)
                SlimeToggleGroup<String>(
                  semanticLabel: const ['Small', 'Medium', 'Large'][i],
                  size: SlimeToggleSize.values[i],
                  items: const [
                    SlimeToggleGroupItem(value: 'b', icon: SlimeIcon(SlimeIcons.bold), semanticLabel: 'Bold'),
                    SlimeToggleGroupItem(value: 'i', icon: SlimeIcon(SlimeIcons.italic), semanticLabel: 'Italic'),
                    SlimeToggleGroupItem(value: 'u', icon: SlimeIcon(SlimeIcons.underline), semanticLabel: 'Underline'),
                  ],
                  value: _sizes[i],
                  onChanged: (v) => setState(() => _sizes[i] = v),
                ),
            ],
          ),
        ),
        DemoSection(
          title: 'Outline, with labels',
          description: 'A see-through bar. This one always keeps a choice.',
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SlimeToggleGroup<String>(
              semanticLabel: 'Range',
              variant: SlimeToggleVariant.outline,
              allowEmpty: false,
              color: SlimeColor.ocean,
              items: const [
                SlimeToggleGroupItem(value: 'day', label: Text('Day')),
                SlimeToggleGroupItem(value: 'week', label: Text('Week')),
                SlimeToggleGroupItem(value: 'month', label: Text('Month')),
                SlimeToggleGroupItem(value: 'year', label: Text('Year')),
              ],
              value: _range,
              onChanged: (v) => setState(() => _range = v),
            ),
          ),
        ),
        DemoSection(
          title: 'Disabled',
          description: 'A disabled item, and a disabled group.',
          child: DemoWrap(
            spacing: 18,
            children: [
              SlimeToggleGroup<String>(
                semanticLabel: 'View',
                items: const [
                  SlimeToggleGroupItem(value: 'list', icon: SlimeIcon(SlimeIcons.menu), label: Text('List')),
                  SlimeToggleGroupItem(value: 'grid', icon: SlimeIcon(SlimeIcons.layers), label: Text('Grid')),
                  SlimeToggleGroupItem(
                    value: 'chart',
                    icon: SlimeIcon(SlimeIcons.chart),
                    label: Text('Chart'),
                    enabled: false,
                  ),
                ],
                value: _view,
                onChanged: (v) => setState(() => _view = v),
              ),
              const SlimeToggleGroup<String>(
                semanticLabel: 'Disabled',
                type: SlimeToggleGroupType.multiple,
                items: [
                  SlimeToggleGroupItem(value: 'b', icon: SlimeIcon(SlimeIcons.bold), semanticLabel: 'Bold'),
                  SlimeToggleGroupItem(value: 'i', icon: SlimeIcon(SlimeIcons.italic), semanticLabel: 'Italic'),
                ],
                value: {'b'},
                onChanged: null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
