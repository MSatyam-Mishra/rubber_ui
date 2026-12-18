import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo progressDemo = Demo(
  name: 'Progress',
  group: 'Display',
  description: 'Shows how far a task has come. The rubber fill springs to each new value, thins out as it races '
      'and wobbles when it lands; without a value a gooey blob shuttles back and forth.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ProgressDemo();

class _ProgressDemo extends StatefulWidget {
  const _ProgressDemo();

  @override
  State<_ProgressDemo> createState() => _ProgressDemoState();
}

class _ProgressDemoState extends State<_ProgressDemo> {
  static const _files = 8;
  final math.Random _random = math.Random();
  double _value = 0.33;
  double _upload = 0;
  Timer? _timer;

  bool get _uploading => _timer?.isActive ?? false;

  void _startUpload() {
    _timer?.cancel();
    setState(() => _upload = 0);
    _timer = Timer.periodic(const Duration(milliseconds: 650), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _upload = math.min(1, _upload + 0.04 + _random.nextDouble() * 0.12);
        if (_upload >= 1) timer.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final type = theme.typography;
    final done = (_upload * _files).floor();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Value',
          description: 'Jump between values and watch the fill overshoot and settle.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SlimeProgress(value: _value, semanticLabel: 'Example progress'),
              ),
              const SizedBox(height: 16),
              DemoWrap(
                spacing: 8,
                children: [
                  for (final v in const [0.0, 0.25, 0.5, 0.75, 1.0])
                    SlimeButton(
                      size: SlimeButtonSize.sm,
                      variant: _value == v ? SlimeButtonVariant.primary : SlimeButtonVariant.secondary,
                      onPressed: () => setState(() => _value = v),
                      child: Text('${(v * 100).round()}%'),
                    ),
                  SlimeButton(
                    size: SlimeButtonSize.sm,
                    variant: SlimeButtonVariant.outline,
                    leading: const SlimeIcon(SlimeIcons.sparkles),
                    onPressed: () => setState(() => _value = _random.nextDouble()),
                    child: const Text('Random'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DemoCaption('value: ${_value.toStringAsFixed(2)}'),
            ],
          ),
        ),
        DemoSection(
          title: 'Upload',
          description: 'The value climbs in uneven steps, like a real upload.',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SlimeCard(
              padding: const EdgeInsets.all(20),
              gap: 14,
              title: const Text('rubber-duck-assets.zip'),
              description: Text(
                _upload >= 1
                    ? 'All $_files files uploaded.'
                    : (_uploading ? 'Uploading $done of $_files files...' : 'Ready to upload $_files files.'),
              ),
              action: SlimeBadge(
                variant: _upload >= 1 ? SlimeBadgeVariant.success : SlimeBadgeVariant.secondary,
                child: Text('${(_upload * 100).round()}%'),
              ),
              footer: Align(
                alignment: Alignment.centerLeft,
                child: SlimeButton(
                  size: SlimeButtonSize.sm,
                  leading: SlimeIcon(_upload > 0 ? SlimeIcons.refresh : SlimeIcons.upload),
                  onPressed: _uploading ? null : _startUpload,
                  child: Text(_upload > 0 ? 'Upload again' : 'Start upload'),
                ),
              ),
              child: SlimeProgress(
                value: _upload,
                color: _upload >= 1 ? theme.success : null,
                semanticLabel: 'Upload',
                semanticsValue: '$done of $_files files',
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'Indeterminate',
          description: 'Pass no value while the length of the task is unknown.',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const SlimeSpinner(size: 16),
                    const SizedBox(width: 10),
                    Flexible(child: Text('Connecting to the rubber mine...', style: type.muted)),
                  ],
                ),
                const SizedBox(height: 12),
                const SlimeProgress(semanticLabel: 'Connecting'),
                const SizedBox(height: 20),
                SlimeProgress(height: 22, color: theme.secondary, semanticLabel: 'Syncing'),
              ],
            ),
          ),
        ),
        DemoSection(
          title: 'Colors and sizes',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, color, height, value) in [
                  ('Lime', SlimeColor.lime, 8.0, 0.82),
                  ('Ocean', SlimeColor.ocean, 12.0, 0.64),
                  ('Honey', SlimeColor.honey, 16.0, 0.45),
                  ('Cherry', SlimeColor.cherry, 20.0, 0.27),
                  ('Bubblegum', SlimeColor.bubblegum, 26.0, 0.9),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        SizedBox(width: 84, child: Text(label, style: type.small)),
                        Expanded(child: SlimeProgress(value: value, color: color, height: height, semanticLabel: label)),
                        SizedBox(
                          width: 46,
                          child: Text('${(value * 100).round()}%', textAlign: TextAlign.end, style: type.small),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
