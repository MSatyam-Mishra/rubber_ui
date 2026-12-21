import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The "material" of a rubber surface: an iridescent gradient plus the
/// colors used for its glossy rim, its depth/shadow and the content on top.
///
/// Use one of the presets ([holo], [lime], [ocean], ...), keep an exact
/// gradient with [RubberColor.gradient], build a classic two-color rubber
/// with [RubberColor.twoTone], or derive a full holographic set from a single
/// color with [RubberColor.fromSeed].
@immutable
class RubberColor {
  const RubberColor({
    required this.colors,
    required this.rim,
    required this.deep,
    required this.on,
    this.glitter = const Color(0xFFFFFFFF),
    this.opacity = 0.94,
  });

  /// Gradient stops that sweep diagonally across the surface. They shift as
  /// the pointer hovers, like tilting a holographic sticker.
  final List<Color> colors;

  /// Bright color of the glossy edge, the inner lip and the highlights.
  final Color rim;

  /// Shadow / depth tint, used for the drop shadow and inner shading.
  final Color deep;

  /// Color for text and icons placed on this surface.
  final Color on;

  /// Color of the glitter dots and star sparkles.
  final Color glitter;

  /// How opaque the rubber is (1 = solid, lower = more see-through jelly).
  final double opacity;

  /// A representative flat color of this surface.
  Color get base => Color.lerp(colors.first, colors[colors.length ~/ 2], 0.5)!;

  /// Two-color mode: a simple gradient from [a] to [b] with glossy rubber
  /// lighting derived from both.
  factory RubberColor.twoTone(
    Color a,
    Color b, {
    Color? on,
    double opacity = 0.94,
  }) {
    final mid = Color.lerp(a, b, 0.5)!;
    final hsl = HSLColor.fromColor(mid);
    final ha = HSLColor.fromColor(a), hb = HSLColor.fromColor(b);
    // A bright, saturated midpoint keeps complementary pairs from going muddy.
    final sheen = hsl
        .withLightness((hsl.lightness + 0.1).clamp(0.0, 0.93))
        .withSaturation(
          ha.saturation > hb.saturation ? ha.saturation : hb.saturation,
        )
        .toColor();
    return RubberColor(
      colors: [a, sheen, b],
      rim: hsl
          .withLightness((hsl.lightness + 0.35).clamp(0.0, 0.97))
          .withSaturation((hsl.saturation * 0.6).clamp(0.0, 1.0))
          .toColor(),
      deep: hsl
          .withLightness((hsl.lightness - 0.38).clamp(0.05, 1.0))
          .toColor(),
      on: on ?? _contentColorFor(mid),
      opacity: opacity,
    );
  }

  /// Your gradient, kept exactly: [colors] run from start to end (the stops of
  /// a CSS `linear-gradient` work as they are). The rim comes from the
  /// lightest stop, the depth from the darkest, and the ink is whichever of
  /// white or a dark tint reads best over the middle of the gradient.
  factory RubberColor.gradient(
    List<Color> colors, {
    Color? on,
    double opacity = 0.94,
  }) {
    assert(colors.length >= 2, 'A gradient needs at least two colors.');
    final byLight = [...colors]
      ..sort((a, b) => a.computeLuminance().compareTo(b.computeLuminance()));
    final light = HSLColor.fromColor(byLight.last);
    final dark = HSLColor.fromColor(byLight.first);
    final mid = _at(colors, 0.5);
    return RubberColor(
      colors: List<Color>.unmodifiable(colors),
      rim: light
          .withLightness((light.lightness + 0.3).clamp(0.0, 0.97))
          .withSaturation((light.saturation * 0.6).clamp(0.0, 1.0))
          .toColor(),
      deep: dark
          .withLightness((dark.lightness - 0.3).clamp(0.04, 1.0))
          .toColor(),
      on:
          on ??
          _inkOver([
            mid,
            Color.lerp(colors.first, colors[colors.length ~/ 2], 0.5)!,
          ]),
      opacity: opacity,
    );
  }

  /// The color [t] of the way along evenly spaced [colors].
  static Color _at(List<Color> colors, double t) {
    final x = t * (colors.length - 1);
    final i = x.floor().clamp(0, colors.length - 2);
    return Color.lerp(colors[i], colors[i + 1], x - i)!;
  }

  /// White, or a dark tint of the first of [backs]: whichever keeps the
  /// better contrast over all of them.
  static Color _inkOver(List<Color> backs) {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      return (la > lb ? la + 0.05 : lb + 0.05) /
          (la > lb ? lb + 0.05 : la + 0.05);
    }

    double worst(Color ink) =>
        backs.map((b) => contrast(ink, b)).reduce((x, y) => x < y ? x : y);
    final hsl = HSLColor.fromColor(backs.first);
    final dark = hsl
        .withLightness(0.1)
        .withSaturation((hsl.saturation * 0.8).clamp(0.0, 1.0))
        .toColor();
    const white = Color(0xFFFFFFFF);
    return worst(white) >= worst(dark) ? white : dark;
  }

  /// Builds a holographic set (four shifted hues) from one seed color.
  factory RubberColor.fromSeed(Color seed, {Color? on, double opacity = 0.94}) {
    final hsl = HSLColor.fromColor(seed);
    Color shift(double dh, double dl) => hsl
        .withHue((hsl.hue + dh) % 360)
        .withLightness((hsl.lightness + dl).clamp(0.0, 0.95))
        .toColor();
    return RubberColor(
      colors: [shift(-16, 0.06), seed, shift(24, 0.1), shift(58, 0.12)],
      rim: hsl.withLightness((hsl.lightness + 0.38).clamp(0.0, 0.97)).toColor(),
      deep: hsl
          .withLightness((hsl.lightness - 0.38).clamp(0.05, 1.0))
          .toColor(),
      on: on ?? _contentColorFor(seed),
      opacity: opacity,
    );
  }

  /// Solid mode: one flat color, no gradient. The rubber still gets its
  /// glossy rim, highlights, texture and depth (unless the finish is matte).
  factory RubberColor.solid(Color color, {Color? on, double opacity = 0.94}) {
    final hsl = HSLColor.fromColor(color);
    return RubberColor(
      colors: [color, color],
      rim: hsl
          .withLightness((hsl.lightness + 0.32).clamp(0.0, 0.97))
          .withSaturation((hsl.saturation * 0.6).clamp(0.0, 1.0))
          .toColor(),
      deep: hsl
          .withLightness((hsl.lightness - 0.38).clamp(0.05, 1.0))
          .toColor(),
      on: on ?? _contentColorFor(color),
      opacity: opacity,
    );
  }

  /// Whether every gradient stop is the same color.
  bool get isSolid => colors.every((c) => c == colors.first);

  /// This rubber without its gradient: flat [color] (by default [base]),
  /// keeping the rim, depth, ink, glitter and opacity.
  RubberColor toSolid([Color? color]) {
    if (color == null && isSolid) return this;
    final c = color ?? base;
    return copyWith(colors: [c, c]);
  }

  static Color _contentColorFor(Color c) {
    if (c.computeLuminance() > 0.38) {
      final hsl = HSLColor.fromColor(c);
      return hsl
          .withLightness(0.14)
          .withSaturation((hsl.saturation * 0.8).clamp(0.0, 1.0))
          .toColor();
    }
    return const Color(0xFFFFFFFF);
  }

  RubberColor copyWith({
    List<Color>? colors,
    Color? rim,
    Color? deep,
    Color? on,
    Color? glitter,
    double? opacity,
  }) {
    return RubberColor(
      colors: colors ?? this.colors,
      rim: rim ?? this.rim,
      deep: deep ?? this.deep,
      on: on ?? this.on,
      glitter: glitter ?? this.glitter,
      opacity: opacity ?? this.opacity,
    );
  }

  // ---------------------------------------------------------------- presets

  /// Lavender / periwinkle / sky / pink: the signature holographic rubber.
  static const RubberColor holo = RubberColor(
    colors: [
      Color(0xFFC3B1FF),
      Color(0xFF93B4FF),
      Color(0xFFA9E0FF),
      Color(0xFFF4BDF3),
    ],
    rim: Color(0xFFF7F3FF),
    deep: Color(0xFF4B3FA8),
    on: Color(0xFF1B1546),
  );

  static const RubberColor lime = RubberColor(
    colors: [
      Color(0xFFB9F5A0),
      Color(0xFF7EE6C4),
      Color(0xFFE4F79C),
      Color(0xFFA6E9FF),
    ],
    rim: Color(0xFFF4FFF0),
    deep: Color(0xFF2F8A5A),
    on: Color(0xFF0E3321),
  );

  static const RubberColor ocean = RubberColor(
    colors: [
      Color(0xFF8FD3FF),
      Color(0xFF86A8FF),
      Color(0xFFB5F0FF),
      Color(0xFFC7B8FF),
    ],
    rim: Color(0xFFF0FAFF),
    deep: Color(0xFF2A5FB0),
    on: Color(0xFF0A2548),
  );

  static const RubberColor honey = RubberColor(
    colors: [
      Color(0xFFFFD98A),
      Color(0xFFFFB48F),
      Color(0xFFFFF1A8),
      Color(0xFFFFC6DD),
    ],
    rim: Color(0xFFFFFBEF),
    deep: Color(0xFFB8761E),
    on: Color(0xFF3F2604),
  );

  static const RubberColor cherry = RubberColor(
    colors: [
      Color(0xFFFF9DAE),
      Color(0xFFFF7FA6),
      Color(0xFFFFC0DA),
      Color(0xFFFFB08F),
    ],
    rim: Color(0xFFFFF2F5),
    deep: Color(0xFFB23A58),
    on: Color(0xFF4A0B1C),
  );

  static const RubberColor grape = RubberColor(
    colors: [
      Color(0xFFCDA8FF),
      Color(0xFFA58BFF),
      Color(0xFFE6B5FF),
      Color(0xFF9FC1FF),
    ],
    rim: Color(0xFFFAF3FF),
    deep: Color(0xFF5B2FB0),
    on: Color(0xFF230B4D),
  );

  static const RubberColor bubblegum = RubberColor(
    colors: [
      Color(0xFFFFB3E0),
      Color(0xFFFF9BCB),
      Color(0xFFFFD1F0),
      Color(0xFFD8B4FF),
    ],
    rim: Color(0xFFFFF3FA),
    deep: Color(0xFFB0407E),
    on: Color(0xFF4A0A2F),
  );

  /// Frosted, nearly clear rubber for large light surfaces.
  static const RubberColor frost = RubberColor(
    colors: [
      Color(0xFFF8F5FF),
      Color(0xFFE9EFFF),
      Color(0xFFEFFAFF),
      Color(0xFFFBEFFC),
    ],
    rim: Color(0xFFFFFFFF),
    deep: Color(0xFF6E64B0),
    on: Color(0xFF1B1640),
    glitter: Color(0xFFB7A9FF),
  );

  /// A softer lilac frost, used for secondary controls on light themes.
  static const RubberColor lilac = RubberColor(
    colors: [
      Color(0xFFE3DAFF),
      Color(0xFFD3DEFF),
      Color(0xFFE5F1FF),
      Color(0xFFF6DDF6),
    ],
    rim: Color(0xFFFFFFFF),
    deep: Color(0xFF5A4FA3),
    on: Color(0xFF231C55),
  );

  /// Dark smoky holographic glass for large dark surfaces.
  static const RubberColor nebula = RubberColor(
    colors: [
      Color(0xFF2B2557),
      Color(0xFF1F2B5C),
      Color(0xFF24345E),
      Color(0xFF3A2558),
    ],
    rim: Color(0xFFB9B0FF),
    deep: Color(0xFF000000),
    on: Color(0xFFEDEAFF),
  );

  /// A brighter dark rubber, used for secondary controls on dark themes.
  static const RubberColor dusk = RubberColor(
    colors: [
      Color(0xFF3D3478),
      Color(0xFF2F3D7E),
      Color(0xFF354872),
      Color(0xFF4D3375),
    ],
    rim: Color(0xFFCFC7FF),
    deep: Color(0xFF000000),
    on: Color(0xFFF1EEFF),
  );

  /// Bright presets, handy for picking a color from a name (avatars).
  static const List<RubberColor> palette = [
    holo,
    lime,
    ocean,
    honey,
    cherry,
    grape,
    bubblegum,
  ];

  /// Picks a stable color from [palette] for any string.
  static RubberColor pick(String key) {
    var h = 7;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return palette[h % palette.length];
  }

  static RubberColor lerp(RubberColor a, RubberColor b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    final n = a.colors.length > b.colors.length
        ? a.colors.length
        : b.colors.length;
    Color at(List<Color> l, int i) =>
        l[(i * l.length / n).floor().clamp(0, l.length - 1)];
    return RubberColor(
      colors: [
        for (var i = 0; i < n; i++)
          Color.lerp(at(a.colors, i), at(b.colors, i), t)!,
      ],
      rim: Color.lerp(a.rim, b.rim, t)!,
      deep: Color.lerp(a.deep, b.deep, t)!,
      on: Color.lerp(a.on, b.on, t)!,
      glitter: Color.lerp(a.glitter, b.glitter, t)!,
      opacity: a.opacity + (b.opacity - a.opacity) * t,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RubberColor &&
          listEquals(other.colors, colors) &&
          other.rim == rim &&
          other.deep == deep &&
          other.on == on &&
          other.glitter == glitter &&
          other.opacity == opacity;

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(colors), rim, deep, on, glitter, opacity);
}
