import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

/// One page of the gallery.
@immutable
class Demo {
  const Demo({
    required this.name,
    required this.group,
    required this.description,
    required this.builder,
  });

  /// Component name, e.g. `Button`.
  final String name;

  /// Sidebar group, e.g. `Forms`.
  final String group;

  /// One or two sentences shown under the title.
  final String description;

  /// Builds the page body (usually a column of [DemoSection]s).
  final WidgetBuilder builder;

  /// URL-friendly id, e.g. `date-picker`.
  String get slug => name.toLowerCase().replaceAll(' ', '-');
}

/// A titled block on a demo page.
class DemoSection extends StatelessWidget {
  const DemoSection({
    super.key,
    required this.title,
    this.description,
    required this.child,
  });

  final String title;
  final String? description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final host = DemoSectionHost.maybeOf(context);
    if (host != null) return host.builder(context, this);
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return Padding(
      padding: const EdgeInsets.only(bottom: 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: type.h4),
          if (description != null) ...[
            const SizedBox(height: 4),
            Text(description!, style: type.muted.copyWith(fontSize: 13.5)),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Lets an app that embeds the demos (the documentation site) render every
/// [DemoSection] below it its own way, e.g. with a Preview / Code switch.
class DemoSectionHost extends InheritedWidget {
  const DemoSectionHost({
    super.key,
    required this.builder,
    required super.child,
  });

  final Widget Function(BuildContext context, DemoSection section) builder;

  static DemoSectionHost? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DemoSectionHost>();

  @override
  bool updateShouldNotify(DemoSectionHost oldWidget) =>
      oldWidget.builder != builder;
}

/// Lays demo widgets out in a wrapping row with consistent spacing.
class DemoWrap extends StatelessWidget {
  const DemoWrap({super.key, required this.children, this.spacing = 14});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}

/// Small muted caption, e.g. to print the current value of a control.
class DemoCaption extends StatelessWidget {
  const DemoCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Text(
      text,
      style: theme.typography.small.copyWith(
        color: theme.mutedForeground,
        fontWeight: FontWeight.w400,
      ),
    );
  }
}

/// Shown for components that are not built yet.
class DemoPlaceholder extends StatelessWidget {
  const DemoPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const RubberAlert(
      title: Text('Coming soon'),
      description: Text('This component is still being poured into its mold.'),
    );
  }
}

/// A custom texture: rows of little hearts floating upward.
final RubberTexture heartsTexture = RubberTexture.custom((canvas, ctx) {
  final w = ctx.size.width, h = ctx.size.height;
  const gap = 24.0;
  final rise = (ctx.time * 7) % (gap * 2);
  final paint = Paint()
    ..color = const Color(0xFFFFFFFF)
        .withValues(alpha: (ctx.darkRubber ? 0.3 : 0.6) * ctx.strength);
  var row = 0;
  for (var y = -rise; y < h + gap; y += gap, row++) {
    final xo = row.isOdd ? gap / 2 : 0.0;
    for (var x = xo - gap; x < w + gap; x += gap) {
      canvas.drawPath(
        _heartPath(Offset(x + ctx.tilt.dx * 2, y + ctx.tilt.dy * 2), 4.5),
        paint,
      );
    }
  }
});

Path _heartPath(Offset c, double s) {
  return Path()
    ..moveTo(c.dx, c.dy + s)
    ..cubicTo(
      c.dx - s * 1.6,
      c.dy,
      c.dx - s * 0.9,
      c.dy - s * 1.4,
      c.dx,
      c.dy - s * 0.45,
    )
    ..cubicTo(
      c.dx + s * 0.9,
      c.dy - s * 1.4,
      c.dx + s * 1.6,
      c.dy,
      c.dx,
      c.dy + s,
    )
    ..close();
}

/// A layered texture: rising bubbles with a light dusting of glitter.
final RubberTexture bubblyGlitter = RubberTexture.layered(const [
  RubberBubblesTexture(),
  RubberGlitterTexture(density: 0.6, stars: false),
]);

/// Textures offered in the settings bar: the built-ins plus two custom ones.
final List<(String, RubberTexture)> textureChoices = [
  ...RubberTexture.builtIns,
  ('Hearts (custom)', heartsTexture),
  ('Bubbles + glitter', bubblyGlitter),
];

String finishName(RubberFinish f) => switch (f) {
  RubberFinish.glossy => 'Glossy',
  RubberFinish.satin => 'Satin',
  RubberFinish.matte => 'Matte',
};

/// Lets a gallery page read and change the gallery-wide color settings.
class ShowcaseControls extends InheritedWidget {
  const ShowcaseControls({
    super.key,
    required this.scheme,
    required this.gradient,
    required this.onScheme,
    required this.onGradient,
    required super.child,
  });

  final RubberScheme scheme;
  final bool gradient;
  final ValueChanged<RubberScheme> onScheme;
  final ValueChanged<bool> onGradient;

  static ShowcaseControls? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShowcaseControls>();

  @override
  bool updateShouldNotify(ShowcaseControls oldWidget) =>
      oldWidget.scheme != scheme || oldWidget.gradient != gradient;
}

/// A small flat dot showing a rubber's gradient (or its one color when solid).
class ColorSwatchDot extends StatelessWidget {
  const ColorSwatchDot({super.key, required this.color, this.size = 14});

  final RubberColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final solid = color.isSolid;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: solid ? color.colors.first : null,
        gradient: solid
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: color.colors,
              ),
        border: Border.all(color: color.rim.withValues(alpha: 0.9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: color.deep.withValues(alpha: 0.35),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    );
  }
}
