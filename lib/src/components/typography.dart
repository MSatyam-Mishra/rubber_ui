import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'separator.dart';

/// Monospace font stack used by [RubberInlineCode].
const String _monoFamily = 'Consolas';
const List<String> _monoFallback = [
  'Cascadia Mono',
  'Menlo',
  'SF Mono',
  'Roboto Mono',
  'Courier New',
  'monospace',
];

/// Shared plumbing of the text styles below: plain text or a rich span,
/// with a base style that inherits the ambient text color unless the style
/// sets its own.
abstract class _RubberText extends StatelessWidget {
  const _RubberText({
    super.key,
    this.text,
    this.span,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.style,
  });

  final String? text;
  final InlineSpan? span;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextStyle? style;

  TextStyle baseStyle(RubberThemeData theme);

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final s = baseStyle(theme).merge(style);
    final o = overflow ?? (maxLines != null ? TextOverflow.ellipsis : null);
    if (span != null) {
      return Text.rich(
        span!,
        style: s,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: o,
      );
    }
    return Text(
      text ?? '',
      style: s,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: o,
    );
  }
}

/// The parts of a typography style that do not fix the text color, so text
/// stays readable inside colored rubber (it inherits `color.on`).
TextStyle _shape(TextStyle s) => TextStyle(
  fontSize: s.fontSize,
  fontWeight: s.fontWeight,
  height: s.height,
  letterSpacing: s.letterSpacing,
);

/// A heading, level 1 (page title) to 4 (small section title).
///
/// With [holo] the text is filled with the theme's holographic primary
/// gradient (deepened on light pages so it stays readable). Level 2 has an
/// embossed groove underneath by default (see [divider]); give a level-2
/// heading a bounded width (it stretches the groove across it).
class RubberHeading extends StatelessWidget {
  const RubberHeading(
    String this.text, {
    super.key,
    this.level = 1,
    this.holo = false,
    this.divider,
    this.textAlign,
    this.maxLines,
    this.style,
  }) : span = null,
       assert(level >= 1 && level <= 4);

  /// A heading made of a rich [span].
  const RubberHeading.rich(
    InlineSpan this.span, {
    super.key,
    this.level = 1,
    this.holo = false,
    this.divider,
    this.textAlign,
    this.maxLines,
    this.style,
  }) : text = null,
       assert(level >= 1 && level <= 4);

  final String? text;
  final InlineSpan? span;

  /// 1 to 4.
  final int level;

  /// Fill the glyphs with the holographic primary gradient.
  final bool holo;

  /// Draw a groove under the heading. Defaults to true for level 2.
  final bool? divider;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextStyle? style;

  /// The holographic gradient used for [holo] text in [theme]: the primary
  /// gradient, darkened on a light page and lightened on a dark one so the
  /// glyphs always read.
  static List<Color> holoColors(RubberThemeData theme) {
    final colors = theme.primary.colors;
    return [
      for (final c in colors)
        () {
          final hsl = HSLColor.fromColor(c);
          if (theme.glow) {
            return hsl.withLightness(math.max(hsl.lightness, 0.66)).toColor();
          }
          return hsl
              .withLightness(math.min(hsl.lightness, 0.47))
              .withSaturation(math.min(1.0, hsl.saturation * 1.05 + 0.15))
              .toColor();
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    final base = _shape(switch (level) {
      1 => type.h1,
      2 => type.h2,
      3 => type.h3,
      _ => type.h4,
    }).merge(style);
    final o = maxLines != null ? TextOverflow.ellipsis : null;
    Widget result = span != null
        ? Text.rich(
            span!,
            style: base,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: o,
          )
        : Text(
            text!,
            style: base,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: o,
          );
    if (holo) {
      final colors = holoColors(theme);
      result = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => ui.Gradient.linear(
          bounds.topLeft,
          Offset(bounds.right, bounds.top + bounds.height * 0.6),
          colors,
          [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)],
        ),
        child: result,
      );
      // Hug the glyphs so the whole gradient shows even when the heading is
      // stretched across a wide column.
      result = Align(
        widthFactor: 1,
        alignment: switch (textAlign) {
          TextAlign.center => Alignment.topCenter,
          TextAlign.right => Alignment.topRight,
          TextAlign.end => AlignmentDirectional.topEnd,
          TextAlign.left => Alignment.topLeft,
          _ => AlignmentDirectional.topStart,
        },
        child: result,
      );
    }
    result = Semantics(header: true, child: result);
    if (divider ?? level == 2) {
      result = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [result, const SizedBox(height: 4), const RubberSeparator()],
      );
    }
    return result;
  }
}

/// Body copy with comfortable line height.
class RubberParagraph extends _RubberText {
  const RubberParagraph(
    String text, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(text: text);

  /// A paragraph made of a rich [span] (e.g. with [RubberInlineCode.span]).
  const RubberParagraph.rich(
    InlineSpan span, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(span: span);

  @override
  TextStyle baseStyle(RubberThemeData theme) =>
      const TextStyle(fontSize: 15, height: 1.7);
}

/// A larger, muted introduction under a page title.
class RubberLead extends _RubberText {
  const RubberLead(
    String text, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(text: text);

  const RubberLead.rich(
    InlineSpan span, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(span: span);

  @override
  TextStyle baseStyle(RubberThemeData theme) =>
      _shape(theme.typography.lead).copyWith(color: theme.mutedForeground);
}

/// Larger, semibold text for emphasis.
class RubberLarge extends _RubberText {
  const RubberLarge(
    String text, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(text: text);

  const RubberLarge.rich(
    InlineSpan span, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(span: span);

  @override
  TextStyle baseStyle(RubberThemeData theme) => _shape(theme.typography.large);
}

/// Small, medium-weight text (captions, fine print).
class RubberSmall extends _RubberText {
  const RubberSmall(
    String text, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(text: text);

  const RubberSmall.rich(
    InlineSpan span, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(span: span);

  @override
  TextStyle baseStyle(RubberThemeData theme) => _shape(theme.typography.small);
}

/// De-emphasized text in the muted foreground color.
class RubberMuted extends _RubberText {
  const RubberMuted(
    String text, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(text: text);

  const RubberMuted.rich(
    InlineSpan span, {
    super.key,
    super.textAlign,
    super.maxLines,
    super.overflow,
    super.style,
  }) : super(span: span);

  @override
  TextStyle baseStyle(RubberThemeData theme) =>
      _shape(theme.typography.muted)
          .copyWith(fontSize: 13.5, color: theme.mutedForeground);
}

/// A quotation set off by a small vertical bar of rubber on its left. Hover
/// the bar and it wobbles.
class RubberBlockquote extends StatelessWidget {
  const RubberBlockquote(
    String this.text, {
    super.key,
    this.cite,
    this.color,
    this.style,
  }) : span = null;

  /// A quote made of a rich [span].
  const RubberBlockquote.rich(
    InlineSpan this.span, {
    super.key,
    this.cite,
    this.color,
    this.style,
  }) : text = null;

  final String? text;
  final InlineSpan? span;

  /// Attribution shown under the quote, e.g. "Ada Lovelace".
  final String? cite;

  /// Rubber of the bar. Defaults to the theme's primary.
  final RubberColor? color;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final s = const TextStyle(
      fontSize: 15.5,
      height: 1.65,
      fontStyle: FontStyle.italic,
    ).merge(style);
    final quote = span != null
        ? Text.rich(span!, style: s)
        : Text(text!, style: s);
    return Semantics(
      container: true,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 22, top: 2, bottom: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                quote,
                if (cite != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '\u2014 $cite',
                    style: theme.typography.small.copyWith(
                      color: theme.mutedForeground,
                      fontStyle: FontStyle.normal,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 7,
            child: RubberBody(
              circle: true,
              color: color ?? theme.primary,
              texture: RubberTexture.none,
              elevation: 0.5,
              squishiness: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// A short piece of code in a small rubber well.
///
/// Use [RubberInlineCode.span] to put it inside running text:
///
/// ```dart
/// RubberParagraph.rich(TextSpan(children: [
///   TextSpan(text: 'Run '),
///   RubberInlineCode.span('flutter test'),
///   TextSpan(text: ' before you push.'),
/// ]))
/// ```
class RubberInlineCode extends StatelessWidget {
  const RubberInlineCode(this.code, {super.key, this.style});

  final String code;
  final TextStyle? style;

  /// A [WidgetSpan] that places a [RubberInlineCode] in a line of text.
  static WidgetSpan span(String code, {TextStyle? style}) => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: RubberInlineCode(code, style: style),
  );

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1.5),
      child: RubberBody(
        inset: true,
        texture: RubberTexture.none,
        elevation: 0,
        borderRadius: 6,
        squishiness: 0.5,
        color: theme.surface,
        padding: const EdgeInsets.fromLTRB(6, 1.5, 6, 2),
        child: Text(
          code,
          style: const TextStyle(
            fontFamily: _monoFamily,
            fontFamilyFallback: _monoFallback,
            fontSize: 13,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ).merge(style),
        ),
      ),
    );
  }
}

/// A bulleted list whose bullets are tiny glossy rubber beads, or a
/// numbered list ([ordered]) with the numbers set in little rubber discs.
///
/// Bullets are painted (not simulated), so long lists stay cheap.
class RubberList extends StatelessWidget {
  const RubberList({
    super.key,
    required this.items,
    this.ordered = false,
    this.start = 1,
    this.spacing = 6,
    this.color,
    this.style,
  });

  final List<Widget> items;

  /// Number the items instead of bulleting them.
  final bool ordered;

  /// First number of an [ordered] list.
  final int start;

  /// Vertical gap between items.
  final double spacing;

  /// Rubber of the bullets. Defaults to the theme's primary.
  final RubberColor? color;

  /// Style of the item text (defaults to 15 px with a 1.6 line height).
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final c = theme.resolve(color ?? theme.primary);
    final s = const TextStyle(fontSize: 15, height: 1.6).merge(style);
    final line = (s.fontSize ?? 15) * (s.height ?? 1.6);
    final markerWidth = ordered ? 26.0 : 18.0;
    return Semantics(
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : spacing),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: markerWidth,
                    height: line,
                    child: CustomPaint(
                      painter: _BulletPainter(
                        color: c,
                        index: i,
                        number: ordered ? start + i : null,
                        glow: theme.glow,
                        fontFamily:
                            DefaultTextStyle.of(context).style.fontFamily ??
                            theme.fontFamily,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DefaultTextStyle.merge(style: s, child: items[i]),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A glossy rubber bead (or a numbered disc) drawn in a few cheap strokes.
class _BulletPainter extends CustomPainter {
  _BulletPainter({
    required this.color,
    required this.index,
    required this.number,
    required this.glow,
    required this.fontFamily,
  });

  final RubberColor color;
  final int index;
  final int? number;
  final bool glow;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final r = number != null ? math.min(10.0, size.height / 2 - 1) : 3.6;
    final center = Offset(
      number != null ? r + 1 : size.width / 2 - 2,
      size.height / 2,
    );
    final base = color.colors[index % color.colors.length];
    final oval = Rect.fromCircle(center: center, radius: r);

    // Soft shadow (light) or glow (dark).
    canvas.drawCircle(
      center + Offset(0, r * 0.35),
      r,
      Paint()
        ..color = (glow ? base : color.deep).withValues(
          alpha: glow ? 0.35 : 0.28,
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.45),
    );
    // Body: lit from the top-left, deep at the bottom-right.
    canvas.drawOval(
      oval,
      Paint()
        ..shader = ui.Gradient.radial(
          center + Offset(-r * 0.35, -r * 0.4),
          r * 1.6,
          [
            Color.lerp(color.rim, base, 0.35)!,
            base,
            Color.lerp(base, color.deep, 0.45)!,
          ],
          const [0.0, 0.5, 1.0],
        ),
    );
    // Glossy rim.
    canvas.drawCircle(
      center,
      r - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.45),
    );
    if (number != null) {
      final tp = TextPainter(
        text: TextSpan(
          text: '$number',
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: r * 1.05,
            height: 1,
            fontWeight: FontWeight.w800,
            color: color.on,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
      tp.dispose();
    }
    // Specular highlight.
    canvas.drawCircle(
      center + Offset(-r * 0.38, -r * 0.42),
      math.max(0.9, r * 0.24),
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(_BulletPainter old) =>
      old.color != color ||
      old.index != index ||
      old.number != number ||
      old.glow != glow ||
      old.fontFamily != fontFamily;
}
