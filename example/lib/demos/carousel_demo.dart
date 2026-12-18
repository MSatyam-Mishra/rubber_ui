import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo carouselDemo = Demo(
  name: 'Carousel',
  group: 'Display',
  description: 'Slides you can swipe, drag, step through with the arrows or keys, or let play on their own. '
      'Slides lean and squash with the scroll speed and wobble upright when they land; pulling past either end '
      'stretches them like rubber.',
  builder: _build,
);

Widget _build(BuildContext context) => const _CarouselDemo();

class _CarouselDemo extends StatefulWidget {
  const _CarouselDemo();

  @override
  State<_CarouselDemo> createState() => _CarouselDemoState();
}

class _CarouselDemoState extends State<_CarouselDemo> {
  final SlimeCarouselController _api = SlimeCarouselController();

  @override
  void initState() {
    super.initState();
    _api.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _api.removeListener(_changed);
    _api.dispose();
    super.dispose();
  }

  List<Widget> _cards({required double fontSize, int count = 5}) => [
        for (var i = 0; i < count; i++) _SlideCard(number: i + 1, fontSize: fontSize, color: SlimeColor.palette[i % 7]),
      ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Basic',
          description: 'Drag with the mouse or a finger. Try pulling the first slide to the right.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(width: 360, child: SlimeCarousel(items: _cards(fontSize: 56))),
          ),
        ),
        DemoSection(
          title: 'Sizes',
          description: 'A third of the width per slide: three slides visible, snapping one at a time.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SlimeCarousel(viewportFraction: 1 / 3, spacing: 12, items: _cards(fontSize: 34)),
            ),
          ),
        ),
        DemoSection(
          title: 'Orientation',
          description: 'Vertical carousel with up / down buttons and keys.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 320,
              child: SlimeCarousel(
                axis: Axis.vertical,
                height: 190,
                items: _cards(fontSize: 40),
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'Autoplay and loop',
          description: 'Advances every 3 seconds (paused while hovered) and wraps around at the end.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 360,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SlimeCarousel(
                    controller: _api,
                    loop: true,
                    autoplay: const Duration(seconds: 3),
                    itemAspectRatio: 16 / 10,
                    items: _cards(fontSize: 48),
                  ),
                  const SizedBox(height: 10),
                  Center(child: DemoCaption('Slide ${_api.page + 1} of 5')),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SlideCard extends StatelessWidget {
  const _SlideCard({required this.number, required this.fontSize, required this.color});

  final int number;
  final double fontSize;
  final SlimeColor color;

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    return SlimeBody(
      color: color,
      squishiness: 0.8,
      child: Center(
        child: Text(
          '$number',
          style: theme.typography.h1.copyWith(fontSize: fontSize, color: color.on, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
