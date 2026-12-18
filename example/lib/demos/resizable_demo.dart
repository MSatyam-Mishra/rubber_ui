import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo resizableDemo = Demo(
  name: 'Resizable',
  group: 'Navigation',
  description:
      'Resizable panel groups and layouts with keyboard support. Drag past a panel\'s limit and it '
      'resists like a rubber band, then springs back with a wobble; the grip pill stretches while you drag.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ResizableDemo();

class _ResizableDemo extends StatefulWidget {
  const _ResizableDemo();

  @override
  State<_ResizableDemo> createState() => _ResizableDemoState();
}

class _ResizableDemoState extends State<_ResizableDemo> {
  List<double> _sizes = const [0.25, 0.75];

  String _pct(double v) => '${(v * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);

    Widget frame(double height, Widget group) => SizedBox(
      height: height,
      child: RubberBody(
        color: theme.surface,
        squishiness: 0.2,
        padding: const EdgeInsets.all(6),
        child: group,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Horizontal with a nested vertical group',
          description: 'Each panel has limits: drag a handle past one and feel it pull back.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: frame(
                240,
                RubberResizablePanelGroup(
                  children: [
                    RubberResizablePanel(
                      defaultSize: 0.5,
                      minSize: 0.2,
                      maxSize: 0.75,
                      child: _Tile(label: 'One', color: theme.primary),
                    ),
                    const RubberResizableHandle(),
                    RubberResizablePanel(
                      defaultSize: 0.5,
                      minSize: 0.25,
                      child: RubberResizablePanelGroup(
                        direction: Axis.vertical,
                        children: [
                          RubberResizablePanel(
                            defaultSize: 0.25,
                            minSize: 0.2,
                            child: _Tile(label: 'Two', color: RubberColor.lime),
                          ),
                          const RubberResizableHandle(),
                          RubberResizablePanel(
                            defaultSize: 0.75,
                            minSize: 0.25,
                            child: _Tile(
                              label: 'Three',
                              color: RubberColor.ocean,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'Vertical',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: frame(
                220,
                RubberResizablePanelGroup(
                  direction: Axis.vertical,
                  children: [
                    RubberResizablePanel(
                      defaultSize: 0.25,
                      minSize: 0.2,
                      maxSize: 0.6,
                      child: _Tile(label: 'Header', color: RubberColor.honey),
                    ),
                    const RubberResizableHandle(),
                    RubberResizablePanel(
                      defaultSize: 0.75,
                      minSize: 0.3,
                      child: _Tile(label: 'Content', color: RubberColor.grape),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'With handle',
          description: 'A rubber grip pill. Focus it with Tab and use the arrow keys, Home or End.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  frame(
                    220,
                    RubberResizablePanelGroup(
                      onLayout: (sizes) => setState(() => _sizes = sizes),
                      children: [
                        RubberResizablePanel(
                          defaultSize: 0.25,
                          minSize: 0.15,
                          maxSize: 0.5,
                          child: _Tile(
                            label: 'Sidebar',
                            color: RubberColor.bubblegum,
                          ),
                        ),
                        const RubberResizableHandle(withHandle: true),
                        RubberResizablePanel(
                          defaultSize: 0.75,
                          child: _Tile(
                            label: 'Content',
                            color: theme.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  DemoCaption(
                    'Sidebar ${_pct(_sizes.first)}, content ${_pct(_sizes.last)}',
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

/// A labelled rubber tile that fills its panel (it wobbles as the panel resizes).
class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.color});

  final String label;
  final RubberColor color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: RubberBody(
        color: color,
        squishiness: 0.6,
        child: SizedBox.expand(
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }
}
