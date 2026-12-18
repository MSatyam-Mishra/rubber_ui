import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo themingDemo = Demo(
  name: 'Theming',
  group: 'Getting started',
  description: 'Every component takes its own rubber color, and a theme recolors the whole kit at once. '
      'Pick one of eight color schemes or seed your own, in light or dark, with gradients or flat solid colors.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ThemingDemo();

class _ThemingDemo extends StatefulWidget {
  const _ThemingDemo();

  @override
  State<_ThemingDemo> createState() => _ThemingDemoState();
}

class _ThemingDemoState extends State<_ThemingDemo> {
  bool _on = true;
  bool _checked = true;
  double _slider = 0.4;

  @override
  Widget build(BuildContext context) {
    final controls = ShowcaseControls.maybeOf(context);
    final page = SlimeTheme.of(context);
    final scheme = controls?.scheme ?? SlimeScheme.holo;
    final gradient = controls?.gradient ?? true;

    // A theme like the gallery's, for a preview card.
    SlimeThemeData preview(SlimeThemeData Function(Brightness brightness) make) {
      return make(page.brightness).copyWith(
        wobble: page.wobble,
        texture: page.texture,
        finish: page.finish,
        alive: false,
      );
    }

    SlimeThemeData schemed(SlimeScheme s, bool g) => preview(
          (b) => b == Brightness.dark
              ? SlimeThemeData.dark(scheme: s, gradient: g)
              : SlimeThemeData.light(scheme: s, gradient: g),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Color any component',
          description: 'Pass a SlimeColor: a preset, a two-tone gradient, a full set grown from one seed color, '
              'or one flat solid color.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DemoWrap(
                children: [
                  SlimeButton(color: SlimeColor.lime, onPressed: () {}, child: const Text('Preset')),
                  SlimeButton(
                    color: SlimeColor.twoTone(const Color(0xFFFFB199), const Color(0xFF9CC9FF)),
                    onPressed: () {},
                    child: const Text('Two-tone'),
                  ),
                  SlimeButton(
                    color: SlimeColor.fromSeed(const Color(0xFF39C6B5)),
                    onPressed: () {},
                    child: const Text('From a seed'),
                  ),
                  SlimeButton(
                    color: SlimeColor.solid(const Color(0xFFFF8FC0)),
                    onPressed: () {},
                    child: const Text('Solid'),
                  ),
                  SlimeButton(
                    color: SlimeColor.grape.toSolid(),
                    onPressed: () {},
                    child: const Text('Preset, flattened'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DemoWrap(
                spacing: 18,
                children: [
                  SlimeSwitch(value: _on, color: SlimeColor.ocean, onChanged: (v) => setState(() => _on = v)),
                  SlimeCheckbox(
                    value: _checked,
                    color: SlimeColor.honey,
                    onChanged: (v) => setState(() => _checked = v ?? false),
                  ),
                  const SlimeBadge(color: SlimeColor.bubblegum, child: Text('Badge')),
                  const SizedBox(width: 150, child: SlimeProgress(value: 0.62, color: SlimeColor.cherry)),
                  SizedBox(
                    width: 170,
                    child: SlimeSlider(
                      value: _slider,
                      color: SlimeColor.lime,
                      onChanged: (v) => setState(() => _slider = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const _Code(
                "SlimeButton(color: SlimeColor.lime, ...)\n"
                "SlimeButton(color: SlimeColor.twoTone(Color(0xFFFFB199), Color(0xFF9CC9FF)), ...)\n"
                "SlimeButton(color: SlimeColor.fromSeed(Color(0xFF39C6B5)), ...)\n"
                "SlimeButton(color: SlimeColor.solid(Color(0xFFFF8FC0)), ...)\n"
                "SlimeSwitch(color: SlimeColor.ocean, ...)",
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Color themes',
          description: 'A SlimeScheme tints everything: the page, surfaces, quiet controls, text and the focus ring. '
              'Each works in light and dark. Use one here to recolor the whole gallery.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final s in SlimeScheme.values)
                    _ThemeCard(
                      theme: schemed(s, gradient),
                      title: s.label,
                      inUse: s == scheme,
                      onUse: controls == null ? null : () => controls.onScheme(s),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const _Code(
                "SlimeApp(\n"
                "  theme: dark\n"
                "      ? SlimeThemeData.dark(scheme: SlimeScheme.ocean)\n"
                "      : SlimeThemeData.light(scheme: SlimeScheme.ocean),\n"
                "  home: ...,\n"
                ")",
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Gradient or solid',
          description: 'gradient: false turns every rubber into one flat color, including colors you give a single '
              'component. The gloss, rim, texture and wobble all stay.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final g in [true, false])
                    _ThemeCard(
                      theme: schemed(scheme, g),
                      title: g ? '${scheme.label}, gradient' : '${scheme.label}, solid',
                      inUse: g == gradient,
                      onUse: controls == null ? null : () => controls.onGradient(g),
                      wide: true,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const _Code("SlimeThemeData.dark(scheme: SlimeScheme.sunset, gradient: false)"),
            ],
          ),
        ),
        DemoSection(
          title: 'Your own colors',
          description: 'SlimeThemeData.fromSeed grows a whole theme from one brand color; an accent steers where the '
              'gradient goes. A greyish seed gives a greyish theme.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final (name, seed, accent) in const [
                    ('Teal', Color(0xFF14B8A6), null),
                    ('Rose to amber', Color(0xFFE11D48), Color(0xFFF59E0B)),
                    ('Indigo to cyan', Color(0xFF6366F1), Color(0xFF06B6D4)),
                    ('Cocoa', Color(0xFF9A6B4F), Color(0xFFD9A26A)),
                  ])
                    _ThemeCard(
                      theme: preview(
                        (b) => SlimeThemeData.fromSeed(seed, accent: accent, brightness: b, gradient: gradient),
                      ),
                      title: name,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const _Code(
                "SlimeThemeData.fromSeed(\n"
                "  Color(0xFFE11D48),\n"
                "  accent: Color(0xFFF59E0B),\n"
                "  brightness: Brightness.dark,\n"
                "  gradient: true,\n"
                ")",
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A small slice of an app drawn with [theme]: its page, a rubber card, a
/// button, a switch and a progress bar.
class _ThemeCard extends StatefulWidget {
  const _ThemeCard({required this.theme, required this.title, this.inUse = false, this.onUse, this.wide = false});

  final SlimeThemeData theme;
  final String title;
  final bool inUse;
  final VoidCallback? onUse;
  final bool wide;

  @override
  State<_ThemeCard> createState() => _ThemeCardState();
}

class _ThemeCardState extends State<_ThemeCard> {
  bool _on = true;

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final type = t.typography;
    final border = widget.inUse ? t.focusRing : t.foreground.withValues(alpha: 0.1);
    return SlimeTheme(
      data: t,
      child: DefaultTextStyle(
        style: t.textStyle,
        child: Container(
          width: widget.wide ? 300 : 200,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: t.background,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border, width: widget.inUse ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ColorSwatchDot(color: t.primary, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.large.copyWith(fontSize: 14.5),
                    ),
                  ),
                  if (widget.inUse) SlimeIcon(SlimeIcons.circleCheck, size: 17, color: t.focusRing),
                ],
              ),
              const SizedBox(height: 10),
              SlimeBody(
                color: t.surface,
                squishiness: 0.3,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Rubber card', style: TextStyle(fontWeight: FontWeight.w700, color: t.surface.on)),
                    Text('Muted text on the page', style: type.small.copyWith(color: t.mutedForeground)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (widget.onUse == null)
                          SlimeButton(size: SlimeButtonSize.sm, onPressed: () {}, child: const Text('Button'))
                        else
                          SlimeButton(
                            size: SlimeButtonSize.sm,
                            variant: widget.inUse ? SlimeButtonVariant.secondary : SlimeButtonVariant.primary,
                            onPressed: widget.inUse ? null : widget.onUse,
                            child: Text(widget.inUse ? 'In use' : 'Use'),
                          ),
                        const Spacer(),
                        SlimeSwitch(value: _on, size: SlimeSwitchSize.sm, onChanged: (v) => setState(() => _on = v)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const SlimeProgress(value: 0.62, height: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A block of example code.
class _Code extends StatelessWidget {
  const _Code(this.code);

  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.foreground.withValues(alpha: theme.glow ? 0.06 : 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.foreground.withValues(alpha: 0.08)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text(
          code,
          style: TextStyle(
            fontFamily: 'Consolas',
            fontFamilyFallback: const ['Menlo', 'Courier New', 'monospace'],
            fontSize: 12.5,
            height: 1.55,
            color: theme.foreground.withValues(alpha: 0.86),
          ),
        ),
      ),
    );
  }
}
