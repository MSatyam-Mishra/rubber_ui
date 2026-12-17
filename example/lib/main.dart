import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

void main() => runApp(const ShowcaseApp());

/// Everything the header switches control.
@immutable
class ShowcaseSettings {
  const ShowcaseSettings({
    this.dark = true,
    this.wobble = SlimeWobble.rubber,
    this.texture = SlimeTexture.glitter,
    this.finish = SlimeFinish.glossy,
  });

  final bool dark;
  final SlimeWobble wobble;
  final SlimeTexture texture;
  final SlimeFinish finish;

  ShowcaseSettings copyWith({bool? dark, SlimeWobble? wobble, SlimeTexture? texture, SlimeFinish? finish}) {
    return ShowcaseSettings(
      dark: dark ?? this.dark,
      wobble: wobble ?? this.wobble,
      texture: texture ?? this.texture,
      finish: finish ?? this.finish,
    );
  }
}

class ShowcaseApp extends StatefulWidget {
  const ShowcaseApp({super.key});

  @override
  State<ShowcaseApp> createState() => _ShowcaseAppState();
}

class _ShowcaseAppState extends State<ShowcaseApp> {
  ShowcaseSettings _settings = const ShowcaseSettings();

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    final theme = s.dark
        ? SlimeThemeData.dark(wobble: s.wobble, texture: s.texture, finish: s.finish)
        : SlimeThemeData.light(wobble: s.wobble, texture: s.texture, finish: s.finish);
    return SlimeApp(
      title: 'Slime UI',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: ShowcasePage(settings: s, onChanged: (next) => setState(() => _settings = next)),
    );
  }
}

class ShowcasePage extends StatelessWidget {
  const ShowcasePage({super.key, required this.settings, required this.onChanged});

  final ShowcaseSettings settings;
  final ValueChanged<ShowcaseSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 44, 24, 96),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(settings: settings, onChanged: onChanged),
              const _Section(
                title: 'Textures & finishes',
                subtitle: 'The pattern inside the rubber can be anything: pick a built-in, configure one, layer several, '
                    'or paint your own. Each finish changes how shiny the rubber is.',
                child: _TexturesDemo(),
              ),
              const _Section(
                title: 'Accordion',
                subtitle: 'Springs open with an overshoot; the bottom edge trails the growth and wobbles into place.',
                child: _AccordionDemo(),
              ),
              const _Section(
                title: 'Alert',
                subtitle: 'Lands with a squash when it appears. Press and drag an alert past its edge to stretch it.',
                child: _AlertDemo(),
              ),
              const _Section(
                title: 'Alert Dialog',
                subtitle: 'Drops in, lands with a rubber bounce, pops away on close. Escape also closes it.',
                child: _DialogDemo(),
              ),
              const _Section(
                title: 'Aspect Ratio',
                subtitle: 'Content clipped to a rubber frame. Change the ratio and the frame springs to the new shape.',
                child: _AspectRatioDemo(),
              ),
              const _Section(
                title: 'Avatar',
                subtitle: 'Images are encased in rubber; initials sit on rubber discs. Hover the group to spread it.',
                child: _AvatarDemo(),
              ),
              const _Section(
                title: 'Materials',
                subtitle: 'Every surface takes a SlimeColor: holographic presets, two-tone gradients, or one seed color.',
                child: _MaterialsDemo(),
              ),
              const SizedBox(height: 40),
              Center(
                child: Text(
                  'Built on flutter/widgets.dart only. Zero Material, zero Cupertino.',
                  style: SlimeTheme.of(context).typography.muted.copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ chrome

/// Textures offered in the header: the built-ins plus two custom ones.
final List<(String, SlimeTexture)> _textureChoices = [
  ...SlimeTexture.builtIns,
  ('Hearts (custom)', heartsTexture),
  ('Bubbles + glitter', bubblyGlitter),
];

class _Header extends StatelessWidget {
  const _Header({required this.settings, required this.onChanged});

  final ShowcaseSettings settings;
  final ValueChanged<ShowcaseSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final type = theme.typography;
    final s = settings;
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(right: 4),
          child: SizedBox(
            width: 62,
            child: Text(text, style: type.small.copyWith(color: theme.mutedForeground)),
          ),
        );
    Widget row(String name, List<Widget> pills) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [label(name), ...pills],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox.square(
              dimension: 68,
              child: SlimeBody(
                circle: true,
                color: theme.primary,
                child: const Center(child: SlimeIcon(SlimeIcons.sparkles, size: 30)),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Slime UI', style: type.h1),
                  const SizedBox(height: 4),
                  Text('Squishy, wobbly rubber components for Flutter.', style: type.lead),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Everything on this page is a soft body: hover it, press it, drag an edge outward and let go. '
          'The switches below re-skin the whole page.',
          style: type.muted,
        ),
        const SizedBox(height: 8),
        row('Theme', [
          _Pill(
            label: s.dark ? 'Dark' : 'Light',
            icon: s.dark ? SlimeIcons.moon : SlimeIcons.sun,
            selected: true,
            onPressed: () => onChanged(s.copyWith(dark: !s.dark)),
          ),
        ]),
        row('Wobble', [
          for (final (name, preset) in const [
            ('Firm', SlimeWobble.firm),
            ('Rubber', SlimeWobble.rubber),
            ('Jelly', SlimeWobble.jelly),
          ])
            _Pill(label: name, selected: s.wobble == preset, onPressed: () => onChanged(s.copyWith(wobble: preset))),
        ]),
        row('Finish', [
          for (final f in SlimeFinish.values)
            _Pill(label: _finishName(f), selected: s.finish == f, onPressed: () => onChanged(s.copyWith(finish: f))),
        ]),
        row('Texture', [
          for (final (name, t) in _textureChoices)
            _Pill(label: name, selected: s.texture == t, onPressed: () => onChanged(s.copyWith(texture: t))),
        ]),
      ],
    );
  }
}

String _finishName(SlimeFinish f) => switch (f) {
      SlimeFinish.glossy => 'Glossy',
      SlimeFinish.satin => 'Satin',
      SlimeFinish.matte => 'Matte',
    };

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final type = SlimeTheme.of(context).typography;
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: type.h2),
          const SizedBox(height: 6),
          Text(subtitle, style: type.muted),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.onPressed, this.icon, this.selected = false});

  final String label;
  final SlimeIcons? icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    return SlimePressable(
      circle: true,
      color: selected ? theme.primary : theme.secondary,
      texture: selected ? null : SlimeTexture.none,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[SlimeIcon(icon!, size: 16), const SizedBox(width: 7)],
          Text(label, style: const TextStyle(fontSize: 13.5)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- demos

class _AccordionDemo extends StatelessWidget {
  const _AccordionDemo();

  @override
  Widget build(BuildContext context) {
    return const SlimeAccordion(
      initialValue: {'accessible'},
      items: [
        SlimeAccordionItem(
          value: 'accessible',
          title: Text('Is it accessible?'),
          content: Text(
            'Yes. Each header is a focusable button that reports its expanded state, '
            'and works with Tab, Enter and Space.',
          ),
        ),
        SlimeAccordionItem(
          value: 'styled',
          title: Text('What is it made of?'),
          content: Text(
            'Holographic rubber: an iridescent gradient, glitter and star sparkles, a thick glassy lip '
            'and white specular streaks. Hover a panel and watch the sheen shift with your cursor.',
          ),
        ),
        SlimeAccordionItem(
          value: 'animated',
          title: Text('Is it animated?'),
          content: Text(
            'Every panel is a ring of springs. It opens with an overshoot, its edge trails behind and '
            'wobbles into place, and you can grab an edge and stretch it. Pull too far and it snaps back.',
          ),
        ),
      ],
    );
  }
}

class _AlertDemo extends StatefulWidget {
  const _AlertDemo();

  @override
  State<_AlertDemo> createState() => _AlertDemoState();
}

class _AlertDemoState extends State<_AlertDemo> {
  int _generation = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey(_generation),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SlimeAlert(
          title: Text('Heads up!'),
          description: Text('Every surface is a soft body. Press one and drag past its edge to stretch it.'),
        ),
        const SizedBox(height: 14),
        const SlimeAlert(
          variant: SlimeAlertVariant.info,
          title: Text('New version available'),
          description: Text('Slime UI 0.0.1 ships its first five components.'),
        ),
        const SizedBox(height: 14),
        const SlimeAlert(
          variant: SlimeAlertVariant.success,
          title: Text('Changes saved'),
          description: Text('Everything bounced safely into place.'),
        ),
        const SizedBox(height: 14),
        const SlimeAlert(
          variant: SlimeAlertVariant.warning,
          title: Text('Low elasticity'),
          description: Text('This rubber has been stretched 3 times today. Give it a rest.'),
        ),
        const SizedBox(height: 14),
        const SlimeAlert(
          variant: SlimeAlertVariant.destructive,
          title: Text('Session expired'),
          description: Text('Your session has expired. Please log in again.'),
        ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: _Pill(label: 'Replay entrance', onPressed: () => setState(() => _generation++)),
        ),
      ],
    );
  }
}

class _DialogDemo extends StatefulWidget {
  const _DialogDemo();

  @override
  State<_DialogDemo> createState() => _DialogDemoState();
}

class _DialogDemoState extends State<_DialogDemo> {
  String _result = 'No dialog opened yet.';

  Future<void> _confirm() async {
    final ok = await showSlimeAlertDialog<bool>(
      context: context,
      builder: (context) => const SlimeAlertDialog(
        title: Text('Are you absolutely sure?'),
        description: Text(
          'This action cannot be undone. This will permanently delete your account '
          'and remove your data from our servers.',
        ),
        actions: [
          SlimeAlertDialogCancel(child: Text('Cancel')),
          SlimeAlertDialogAction(child: Text('Continue')),
        ],
      ),
    );
    if (mounted) setState(() => _result = 'Account dialog: ${ok == true ? 'continued' : 'cancelled'}.');
  }

  Future<void> _delete() async {
    final ok = await showSlimeAlertDialog<bool>(
      context: context,
      builder: (context) {
        final theme = SlimeTheme.of(context);
        return SlimeAlertDialog(
          icon: SlimeIcon(SlimeIcons.trash, color: theme.destructive.deep),
          title: const Text('Delete "Rubber Duck" project?'),
          description: const Text('All 42 squishy components and their springs will be gone for good.'),
          actions: const [
            SlimeAlertDialogCancel(child: Text('Keep it')),
            SlimeAlertDialogAction(destructive: true, child: Text('Delete project')),
          ],
        );
      },
    );
    if (mounted) setState(() => _result = 'Delete dialog: ${ok == true ? 'deleted' : 'kept'}.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            SlimePressable(color: theme.primary, onPressed: _confirm, child: const Text('Show Dialog')),
            SlimePressable(
              color: theme.destructive,
              onPressed: _delete,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [SlimeIcon(SlimeIcons.trash, size: 16), SizedBox(width: 8), Text('Delete project')],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(_result, style: theme.typography.muted.copyWith(fontSize: 13)),
      ],
    );
  }
}

class _AspectRatioDemo extends StatefulWidget {
  const _AspectRatioDemo();

  @override
  State<_AspectRatioDemo> createState() => _AspectRatioDemoState();
}

class _AspectRatioDemoState extends State<_AspectRatioDemo> {
  static const _ratios = [('16 : 9', 16 / 9), ('4 : 3', 4 / 3), ('1 : 1', 1.0), ('21 : 9', 21 / 9), ('3 : 4', 3 / 4)];
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final (label, ratio) = _ratios[_index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < _ratios.length; i++)
              _Pill(label: _ratios[i].$1, selected: i == _index, onPressed: () => setState(() => _index = i)),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: SlimeAspectRatio(
              ratio: ratio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const CustomPaint(painter: _ScenePainter()),
                  Align(
                    alignment: const Alignment(0, 0.72),
                    child: SlimeBody(
                      circle: true,
                      color: SlimeTheme.of(context).primary,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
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
          colors: [Color(0xFF1B1650), Color(0xFF4B3A9E), Color(0xFFB487E8), Color(0xFFF7B9D8)],
          stops: [0, 0.38, 0.72, 1],
        ).createShader(rect),
    );
    final rnd = math.Random(4);
    final star = Paint()..color = const Color(0xCCFFFFFF);
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.55), rnd.nextDouble() * 1.3 + 0.3, star);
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
        p.lineTo(x, h * base + math.sin(x / w * math.pi * freq + phase) * h * amp);
      }
      return p
        ..lineTo(w, h)
        ..close();
    }

    canvas.drawPath(hills(0.68, 0.06, 2.2, 0.4), Paint()..color = const Color(0xFF7C64C9));
    canvas.drawPath(hills(0.78, 0.05, 3.1, 2.0), Paint()..color = const Color(0xFF5A46A8));
    canvas.drawPath(hills(0.9, 0.04, 4.0, 1.0), Paint()..color = const Color(0xFF3A2D7A));
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) => false;
}

class _AvatarDemo extends StatelessWidget {
  const _AvatarDemo();

  @override
  Widget build(BuildContext context) {
    final type = SlimeTheme.of(context).typography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Wrap(
          spacing: 18,
          runSpacing: 18,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SlimeAvatar(image: NetworkImage('https://github.com/flutter.png'), name: 'Flutter', size: 72),
            SlimeAvatar(image: NetworkImage('https://github.com/dart-lang.png'), name: 'Dart', size: 60),
            SlimeAvatar(name: 'Ada Lovelace', size: 56),
            SlimeAvatar(name: 'Grace Hopper', size: 48),
            SlimeAvatar(name: 'Alan Turing', size: 40),
            SlimeAvatar(name: 'Linus', size: 32),
          ],
        ),
        const SizedBox(height: 26),
        Text('Group: hover to spread, max 5', style: type.small.copyWith(color: SlimeTheme.of(context).mutedForeground)),
        const SizedBox(height: 12),
        const SlimeAvatarGroup(
          size: 48,
          max: 5,
          children: [
            SlimeAvatar(name: 'Margaret Hamilton'),
            SlimeAvatar(name: 'Katherine Johnson'),
            SlimeAvatar(name: 'Dennis Ritchie'),
            SlimeAvatar(name: 'Barbara Liskov'),
            SlimeAvatar(name: 'Ken Thompson'),
            SlimeAvatar(name: 'Radia Perlman'),
            SlimeAvatar(name: 'Tim Berners-Lee'),
          ],
        ),
      ],
    );
  }
}

class _MaterialsDemo extends StatelessWidget {
  const _MaterialsDemo();

  @override
  Widget build(BuildContext context) {
    final swatches = <(String, SlimeColor)>[
      ('Holo', SlimeColor.holo),
      ('Lime', SlimeColor.lime),
      ('Ocean', SlimeColor.ocean),
      ('Honey', SlimeColor.honey),
      ('Cherry', SlimeColor.cherry),
      ('Grape', SlimeColor.grape),
      ('Bubblegum', SlimeColor.bubblegum),
      ('Two-tone: peach / sky', SlimeColor.twoTone(const Color(0xFFFFB199), const Color(0xFF9CC9FF))),
      ('Two-tone: mint / violet', SlimeColor.twoTone(const Color(0xFF9CF2D3), const Color(0xFFB59CFF))),
      ('From seed: teal', SlimeColor.fromSeed(const Color(0xFF39C6B5))),
    ];
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        for (final (name, color) in swatches)
          SizedBox(
            width: 142,
            height: 92,
            child: SlimeBody(
              color: color,
              padding: const EdgeInsets.all(14),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.2)),
              ),
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------- textures & finishes

/// A custom texture: rows of little hearts floating upward.
final SlimeTexture heartsTexture = SlimeTexture.custom((canvas, ctx) {
  final w = ctx.size.width, h = ctx.size.height;
  const gap = 24.0;
  final rise = (ctx.time * 7) % (gap * 2);
  final paint = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: (ctx.darkRubber ? 0.3 : 0.6) * ctx.strength);
  var row = 0;
  for (var y = -rise; y < h + gap; y += gap, row++) {
    final xo = row.isOdd ? gap / 2 : 0.0;
    for (var x = xo - gap; x < w + gap; x += gap) {
      canvas.drawPath(_heartPath(Offset(x + ctx.tilt.dx * 2, y + ctx.tilt.dy * 2), 4.5), paint);
    }
  }
});

Path _heartPath(Offset c, double s) {
  return Path()
    ..moveTo(c.dx, c.dy + s)
    ..cubicTo(c.dx - s * 1.6, c.dy, c.dx - s * 0.9, c.dy - s * 1.4, c.dx, c.dy - s * 0.45)
    ..cubicTo(c.dx + s * 0.9, c.dy - s * 1.4, c.dx + s * 1.6, c.dy, c.dx, c.dy + s)
    ..close();
}

/// A layered texture: rising bubbles with a light dusting of glitter.
final SlimeTexture bubblyGlitter = SlimeTexture.layered(const [
  SlimeBubblesTexture(),
  SlimeGlitterTexture(density: 0.6, stars: false),
]);

class _TexturesDemo extends StatelessWidget {
  const _TexturesDemo();

  @override
  Widget build(BuildContext context) {
    final type = SlimeTheme.of(context).typography;
    const colors = SlimeColor.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final finish in SlimeFinish.values) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12, top: 6),
            child: Text(_finishName(finish), style: type.large),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < _textureChoices.length; i++)
                SizedBox(
                  width: 140,
                  height: 82,
                  child: SlimeBody(
                    color: colors[i % colors.length],
                    texture: _textureChoices[i].$2,
                    finish: finish,
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        _textureChoices[i].$1,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}