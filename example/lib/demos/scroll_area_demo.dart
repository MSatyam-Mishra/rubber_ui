import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo scrollAreaDemo = Demo(
  name: 'Scroll Area',
  group: 'Navigation',
  description:
      'Augments native scroll with rubber scrollbars: a raised thumb in an inset well that stretches '
      'when you scroll fast, squashes into the ends when you pull past them, and can be dragged.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ScrollAreaDemo();

class _Artwork {
  const _Artwork(this.title, this.artist, this.colors, this.seed);
  final String title;
  final String artist;
  final List<Color> colors;
  final int seed;
}

const List<_Artwork> _artworks = [
  _Artwork('Jelly Sunset', 'Mira Okafor', [
    Color(0xFFFFB199),
    Color(0xFFFF7FA6),
    Color(0xFF8C7CFF),
  ], 3),
  _Artwork('Lagoon Drift', 'Tomas Lindqvist', [
    Color(0xFF7EE6C4),
    Color(0xFF86A8FF),
    Color(0xFF2A5FB0),
  ], 8),
  _Artwork('Honey Static', 'Ana Ferreira', [
    Color(0xFFFFF1A8),
    Color(0xFFFFB48F),
    Color(0xFFB8761E),
  ], 13),
  _Artwork('Nebula Gum', 'Kenji Watanabe', [
    Color(0xFFF4BDF3),
    Color(0xFFA58BFF),
    Color(0xFF1F2B5C),
  ], 21),
  _Artwork('Mint Echo', 'Lena Novak', [
    Color(0xFFE4F79C),
    Color(0xFF7EE6C4),
    Color(0xFF2F8A5A),
  ], 34),
  _Artwork('Night Bloom', 'Sami Haddad', [
    Color(0xFFC3B1FF),
    Color(0xFF5B2FB0),
    Color(0xFF0D0B18),
  ], 55),
];

class _ScrollAreaDemo extends StatelessWidget {
  const _ScrollAreaDemo();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    final tags = [for (var i = 50; i > 0; i--) 'v1.2.0-beta.$i'];

    final tagList = SizedBox(
      width: 230,
      height: 300,
      child: RubberBody(
        color: theme.surface,
        squishiness: 0.3,
        padding: const EdgeInsets.all(4),
        child: RubberScrollArea(
          padding: const EdgeInsets.fromLTRB(16, 14, 22, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tags', style: type.large.copyWith(fontSize: 15)),
              const SizedBox(height: 10),
              for (var i = 0; i < tags.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    tags[i],
                    style: type.body.copyWith(fontSize: 13.5),
                  ),
                ),
                if (i < tags.length - 1)
                  const RubberSeparator(interactive: false),
              ],
            ],
          ),
        ),
      ),
    );

    final gallery = SizedBox(
      height: 300,
      child: RubberBody(
        color: theme.surface,
        squishiness: 0.3,
        padding: const EdgeInsets.all(4),
        child: RubberScrollArea(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < _artworks.length; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                _ArtworkTile(artwork: _artworks[i]),
              ],
            ],
          ),
        ),
      ),
    );

    final inbox = SizedBox(
      height: 280,
      child: RubberBody(
        color: theme.surface,
        squishiness: 0.3,
        padding: const EdgeInsets.all(4),
        child: RubberScrollArea.builder(
          alwaysShowScrollbar: true,
          builder: (context, controller) => ListView.builder(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(16, 8, 24, 8),
            itemCount: 1000,
            itemExtent: 52,
            itemBuilder: (context, i) => _InboxRow(index: i),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Tags',
          description: 'Hover to reveal the scrollbar. Flick the wheel hard to see the thumb stretch.',
          child: Align(alignment: Alignment.topLeft, child: tagList),
        ),
        DemoSection(
          title: 'Horizontal gallery',
          description: 'The thumb rides along the bottom. Drag it, or tap the track to page.',
          child: gallery,
        ),
        DemoSection(
          title: 'Wrapping a ListView',
          description: 'RubberScrollArea.builder wraps any scrollable: here 1,000 rows with the bar always shown.',
          child: inbox,
        ),
      ],
    );
  }
}

class _ArtworkTile extends StatelessWidget {
  const _ArtworkTile({required this.artwork});

  final _Artwork artwork;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RepaintBoundary(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(theme.radius * 0.8),
              child: CustomPaint(
                size: const Size(150, 200),
                painter: _ArtPainter(artwork),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            artwork.title,
            style: type.small.copyWith(fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            'by ${artwork.artist}',
            style: type.small.copyWith(
              color: theme.mutedForeground,
              fontWeight: FontWeight.w400,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Abstract "artwork": a gradient sky with glossy jelly blobs.
class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.art);

  final _Artwork art;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: art.colors,
        ).createShader(rect),
    );
    final r = math.Random(art.seed);
    for (var i = 0; i < 6; i++) {
      final c = Offset(
        r.nextDouble() * size.width,
        r.nextDouble() * size.height,
      );
      final radius = 18 + r.nextDouble() * 46;
      final color = art.colors[r.nextInt(art.colors.length)];
      final blob = Rect.fromCircle(center: c, radius: radius);
      canvas.drawOval(
        blob,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: [
              Color.lerp(color, const Color(0xFFFFFFFF), 0.55)!,
              color,
              color.withValues(alpha: 0.0),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(blob),
      );
    }
    // Glossy sheen across the top.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.45),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.45)),
    );
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art;
}

class _InboxRow extends StatelessWidget {
  const _InboxRow({required this.index});

  final int index;

  static const _senders = [
    'Mira',
    'Tomas',
    'Ana',
    'Kenji',
    'Lena',
    'Sami',
    'Iris',
    'Noah',
  ];
  static const _subjects = [
    'Re: wobble presets',
    'Glitter density review',
    'Weekly jelly sync',
    'Your rubber is ready',
    'Bubbles texture feedback',
    'Invoice #',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    final sender = _senders[index % _senders.length];
    final subject = _subjects[index % _subjects.length];
    final dot = RubberColor.pick(sender).base;
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          child: Text(
            sender[0],
            style: type.small.copyWith(
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1B1640),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sender,
                style: type.small.copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
              ),
              Text(
                subject.endsWith('#') ? '$subject${1000 + index}' : subject,
                style: type.small.copyWith(
                  color: theme.mutedForeground,
                  fontWeight: FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Text(
          '#${index + 1}',
          style: type.small.copyWith(
            color: theme.mutedForeground,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
