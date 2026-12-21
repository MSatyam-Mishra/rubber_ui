import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo sliderDemo = Demo(
  name: 'Slider',
  group: 'Forms',
  description:
      'Pick a value by dragging a rubber ball along a well. The ball squashes when grabbed, stretches '
      'with the speed of the drag and flattens against the ends; stepped sliders spring from step to step with '
      'a little overshoot. Arrow keys, Page Up/Down, Home and End work too.',
  builder: _build,
);

Widget _build(BuildContext context) => const _SliderDemo();

class _SliderDemo extends StatefulWidget {
  const _SliderDemo();

  @override
  State<_SliderDemo> createState() => _SliderDemoState();
}

class _SliderDemoState extends State<_SliderDemo> {
  double _volume = 0.45;
  RubberSliderRangeValues _price = (start: 200, end: 750);
  double _temperature = 0.4;
  double? _committed;
  final List<double> _eq = [0.7, 0.45, 0.6];

  String _money(double v) => '\$${v.round()}';

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Volume',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Row(
              children: [
                RubberIcon(
                  RubberIcons.bell,
                  size: 17,
                  color: theme.mutedForeground,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: RubberSlider(
                    value: _volume,
                    semanticLabel: 'Volume',
                    onChanged: (v) => setState(() => _volume = v),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 40,
                  child: Text(
                    '${(_volume * 100).round()}%',
                    textAlign: TextAlign.end,
                    style: type.small.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        DemoSection(
          title: 'Price range',
          description: 'Two thumbs; the raised fill stretches between them. They never cross.',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('Price', style: type.small),
                    const Spacer(),
                    Text(
                      '${_money(_price.start)} – ${_money(_price.end)}',
                      style: type.small,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                RubberSliderRange(
                  values: _price,
                  min: 0,
                  max: 1000,
                  step: 10,
                  startSemanticLabel: 'Minimum price',
                  endSemanticLabel: 'Maximum price',
                  semanticFormatter: _money,
                  onChanged: (v) => setState(() => _price = v),
                ),
              ],
            ),
          ),
        ),
        DemoSection(
          title: 'Stepped, with a value label',
          description:
              'Snaps to steps of 0.1 on a spring. The dots mark the steps.',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('Temperature', style: type.small),
                    const Spacer(),
                    RubberKbd(_temperature.toStringAsFixed(1)),
                  ],
                ),
                const SizedBox(height: 8),
                RubberSlider(
                  value: _temperature,
                  step: 0.1,
                  ticks: true,
                  color: RubberColor.honey,
                  semanticLabel: 'Temperature',
                  onChanged: (v) => setState(() => _temperature = v),
                  onChangeEnd: (v) => setState(() => _committed = v),
                ),
                const SizedBox(height: 8),
                DemoCaption(
                  _committed == null
                      ? 'Let go to commit a value.'
                      : 'Committed ${_committed!.toStringAsFixed(1)} (onChangeEnd).',
                ),
              ],
            ),
          ),
        ),
        DemoSection(
          title: 'Vertical',
          description: 'A tiny equalizer. Drag up and down.',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _eq.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 160,
                        child: RubberSlider(
                          value: _eq[i],
                          axis: Axis.vertical,
                          divisions: 12,
                          color: const [
                            RubberColor.lime,
                            RubberColor.ocean,
                            RubberColor.bubblegum,
                          ][i],
                          semanticLabel: const ['Bass', 'Mid', 'Treble'][i],
                          onChanged: (v) => setState(() => _eq[i] = v),
                        ),
                      ),
                      const SizedBox(height: 8),
                      DemoCaption(const ['Bass', 'Mid', 'Treble'][i]),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const DemoSection(
          title: 'Disabled',
          child: SizedBox(
            width: 320,
            child: RubberSlider(value: 0.6, onChanged: null),
          ),
        ),
      ],
    );
  }
}
