import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo aspectRatioDemo = Demo(
  name: 'Aspect Ratio',
  group: 'Display',
  description:
      'Displays content within a desired ratio, clipped to a rubber frame. Change the ratio and the frame '
      'springs to the new shape.',
  builder: _build,
);

Widget _build(BuildContext context) =>
    const DemoSection(title: 'Ratios', child: _AspectRatioDemo());

class _AspectRatioDemo extends StatefulWidget {
  const _AspectRatioDemo();

  @override
  State<_AspectRatioDemo> createState() => _AspectRatioDemoState();
}

class _AspectRatioDemoState extends State<_AspectRatioDemo> {
  static const _ratios = [
    ('16 : 9', 16 / 9),
    ('4 : 3', 4 / 3),
    ('1 : 1', 1.0),
    ('21 : 9', 21 / 9),
    ('3 : 4', 3 / 4),
  ];
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final (label, ratio) = _ratios[_index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoWrap(
          spacing: 8,
          children: [
            for (var i = 0; i < _ratios.length; i++)
              RubberButton(
                size: RubberButtonSize.sm,
                pill: true,
                variant: i == _index
                    ? RubberButtonVariant.primary
                    : RubberButtonVariant.secondary,
                onPressed: () => setState(() => _index = i),
                child: Text(_ratios[i].$1),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: RubberAspectRatio(
              ratio: ratio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const CustomPaint(painter: _ScenePainter()),
                  Align(
                    alignment: const Alignment(0, 0.72),
                    child: RubberBody(
                      circle: true,
                      color: RubberTheme.of(context).primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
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

/// A dreamy holographic landscape, painted so the demo needs no assets.
class _ScenePainter extends CustomPainter {
  const _ScenePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1B1650),
            Color(0xFF4B3A9E),
            Color(0xFFB487E8),
            Color(0xFFF7B9D8),
          ],
          stops: [0, 0.38, 0.72, 1],
        ).createShader(rect),
    );
    final rnd = math.Random(4);
    final star = Paint()..color = const Color(0xCCFFFFFF);
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(
        Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.55),
        rnd.nextDouble() * 1.3 + 0.3,
        star,
      );
    }
    final moonC = Offset(w * 0.72, h * 0.34);
    final moonR = math.min(w, h) * 0.16;
    canvas.drawCircle(
      moonC,
      moonR * 1.8,
      Paint()
        ..color = const Color(0x55FFE3F6)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, moonR * 0.8),
    );
    canvas.drawCircle(
      moonC,
      moonR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFFFFFFF), Color(0xFFFFD7EE), Color(0xFFC9B6FF)],
        ).createShader(Rect.fromCircle(center: moonC, radius: moonR)),
    );

    Path hills(double base, double amp, double freq, double phase) {
      final p = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w + 4; x += 4) {
        p.lineTo(
          x,
          h * base + math.sin(x / w * math.pi * freq + phase) * h * amp,
        );
      }
      return p
        ..lineTo(w, h)
        ..close();
    }

    canvas.drawPath(
      hills(0.68, 0.06, 2.2, 0.4),
      Paint()..color = const Color(0xFF7C64C9),
    );
    canvas.drawPath(
      hills(0.78, 0.05, 3.1, 2.0),
      Paint()..color = const Color(0xFF5A46A8),
    );
    canvas.drawPath(
      hills(0.9, 0.04, 4.0, 1.0),
      Paint()..color = const Color(0xFF3A2D7A),
    );
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) => false;
}
