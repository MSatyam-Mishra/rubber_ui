import 'package:flutter/widgets.dart';

import 'rubber_color.dart';
import 'rubber_physics.dart';
import 'rubber_surface.dart';

/// Ready-made color themes, each built on a gradient. The gradient is the
/// primary rubber exactly as listed in [colors]; the page, surfaces, quiet
/// controls, text and focus ring are tinted from [seed]. Every scheme works in
/// light and dark mode, with or without gradients:
///
/// ```dart
/// RubberThemeData.light(scheme: RubberScheme.cobalt)
/// RubberThemeData.dark(scheme: RubberScheme.ember, gradient: false)
/// ```
///
/// For your own brand colors use [RubberThemeData.fromSeed], or pass
/// `primary: RubberColor.gradient([...])` to keep a scheme's page and swap
/// the accent.
enum RubberScheme {
  /// Amber into tangerine.
  ember('Ember', Color(0xFFF46B45), [Color(0xFFEEA849), Color(0xFFF46B45)]),

  /// Pale honey into caramel.
  honey('Honey', Color(0xFFD1913C), [Color(0xFFFFD194), Color(0xFFD1913C)]),

  /// Grapefruit, orange, lemon and lime into mint.
  citrus('Citrus', Color(0xFFFE8944), [
    Color(0xFFE26C65),
    Color(0xFFFE8944),
    Color(0xFFFDAF3F),
    Color(0xFFFCD050),
    Color(0xFFD5E07A),
    Color(0xFF9BDCAA),
  ]),

  /// Coral red into scarlet.
  scarlet('Scarlet', Color(0xFFE53935), [Color(0xFFE35D5B), Color(0xFFE53935)]),

  /// Coral into raspberry.
  raspberry('Raspberry', Color(0xFFF83562), [
    Color(0xFFFF664F),
    Color(0xFFFF4859),
    Color(0xFFF83562),
    Color(0xFFBA346C),
    Color(0xFFA13469),
  ]),

  /// Coral, pink and lilac into sky blue.
  sorbet('Sorbet', Color(0xFFFF6252), [
    Color(0xFFFF6252),
    Color(0xFFFF7B70),
    Color(0xFFFD9598),
    Color(0xFFE3BFD5),
    Color(0xFFB4D4F4),
    Color(0xFF5DB7F2),
  ]),

  /// Pale pink into rose.
  blush('Blush', Color(0xFFEE9CA7), [Color(0xFFFFDDE1), Color(0xFFEE9CA7)]),

  /// Black cherry into hot magenta.
  magenta('Magenta', Color(0xFFFF0084), [Color(0xFF33001B), Color(0xFFFF0084)]),

  /// Crimson into violet.
  berry('Berry', Color(0xFFDC2430), [Color(0xFFDC2430), Color(0xFF7B4397)]),

  /// Burgundy into orchid pink.
  wine('Wine', Color(0xFFA94872), [
    Color(0xFF572A2E),
    Color(0xFF83344B),
    Color(0xFFA94872),
    Color(0xFFBA6297),
    Color(0xFFB47BAE),
  ]),

  /// Soft violet into lilac.
  orchid('Orchid', Color(0xFF966AA4), [
    Color(0xFF70487E),
    Color(0xFF80578F),
    Color(0xFF966AA4),
    Color(0xFFA97FB9),
    Color(0xFFB88FC9),
  ]),

  /// Misty mauve into deep plum.
  plum('Plum', Color(0xFF5F4B61), [
    Color(0xFFD0BFCE),
    Color(0xFFB09BAE),
    Color(0xFF8A7388),
    Color(0xFF5F4B61),
    Color(0xFF3A2D40),
    Color(0xFF1E1726),
  ]),

  /// Night purple into dusty rose.
  dusk('Dusk', Color(0xFF6F3863), [
    Color(0xFF1E1028),
    Color(0xFF2D1738),
    Color(0xFF46234D),
    Color(0xFF6F3863),
    Color(0xFF9C607F),
    Color(0xFFC38D9E),
  ]),

  /// Near-black into deep violet.
  amethyst('Amethyst', Color(0xFF4B0082), [
    Color(0xFF0B0014),
    Color(0xFF140025),
    Color(0xFF1F003E),
    Color(0xFF2E005B),
    Color(0xFF3E0172),
    Color(0xFF4B0082),
  ]),

  /// Indigo into sapphire blue.
  royal('Royal', Color(0xFF363795), [Color(0xFF363795), Color(0xFF005C97)]),

  /// Navy into electric cobalt.
  cobalt('Cobalt', Color(0xFF024BFF), [
    Color(0xFF031852),
    Color(0xFF0028A5),
    Color(0xFF0039E4),
    Color(0xFF024BFF),
    Color(0xFF065EFE),
    Color(0xFF0B70FA),
  ]),

  /// Navy through violet into white.
  twilight('Twilight', Color(0xFF9E6EE5), [
    Color(0xFF071731),
    Color(0xFF162D61),
    Color(0xFF463D98),
    Color(0xFF9E6EE5),
    Color(0xFFD7D6EE),
    Color(0xFFF0F5FE),
  ]),

  /// The deep ocean floor up to shallow aqua.
  deepSea('Deep Sea', Color(0xFF47C6CA), [
    Color(0xFF030712),
    Color(0xFF10233F),
    Color(0xFF194B6D),
    Color(0xFF1A8395),
    Color(0xFF47C6CA),
    Color(0xFFD9FFFF),
  ]),

  /// Sky blue into slate navy.
  harbor('Harbor', Color(0xFF3498DB), [Color(0xFF3498DB), Color(0xFF2C3E50)]),

  /// Denim blue into steel grey.
  steel('Steel', Color(0xFF3D72B4), [Color(0xFF3D72B4), Color(0xFF525252)]),

  /// Sea green into petrol blue.
  teal('Teal', Color(0xFF136A8A), [Color(0xFF267871), Color(0xFF136A8A)]),

  /// Black-green into emerald.
  emerald('Emerald', Color(0xFF00BF8F), [Color(0xFF001510), Color(0xFF00BF8F)]),

  /// Deep teal into pale sand.
  lagoon('Lagoon', Color(0xFF135058), [Color(0xFF135058), Color(0xFFF1F2B5)]),

  /// Bright lime into forest green.
  fern('Fern', Color(0xFFA1E638), [
    Color(0xFFD2FD49),
    Color(0xFFA1E638),
    Color(0xFF61BB3D),
    Color(0xFF28823F),
    Color(0xFF115939),
    Color(0xFF0B3A2E),
  ]),

  /// Charcoal into moss green.
  moss('Moss', Color(0xFF6A9113), [Color(0xFF141517), Color(0xFF6A9113)]),

  /// Olive into pale sage.
  olive('Olive', Color(0xFF757519), [Color(0xFF757519), Color(0xFFCCCCB2)]),

  /// Sand into terracotta clay.
  clay('Clay', Color(0xFF93726D), [
    Color(0xFFCDC3B8),
    Color(0xFFB9A79B),
    Color(0xFFAE978C),
    Color(0xFFA48880),
    Color(0xFF93726D),
  ]),

  /// Warm stone into slate.
  slate('Slate', Color(0xFF304352), [Color(0xFFD7D2CC), Color(0xFF304352)]),

  /// Graphite greys.
  graphite('Graphite', Color(0xFF131418), [
    Color(0xFF131418),
    Color(0xFF1E1F23),
    Color(0xFF2C2C2F),
    Color(0xFF36363A),
    Color(0xFF3D3D41),
  ]),

  /// Black into charcoal.
  onyx('Onyx', Color(0xFF505050), [
    Color(0xFF000000),
    Color(0xFF010101),
    Color(0xFF0C0C0C),
    Color(0xFF282828),
    Color(0xFF3F3F3F),
    Color(0xFF505050),
  ]);

  const RubberScheme(this.label, this.seed, this.colors);

  /// A display name.
  final String label;

  /// The hue that tints the page, surfaces, ink and focus ring.
  final Color seed;

  /// The primary rubber's gradient, from start to end.
  final List<Color> colors;

  /// Where the gradient ends.
  Color get accent => colors.last;

  /// The primary rubber of this scheme: [colors] with derived lighting.
  RubberColor get primary => RubberColor.gradient(colors);
}

/// Visual + physical configuration for every Rubber UI widget below it.
@immutable
class RubberThemeData {
  const RubberThemeData({
    required this.brightness,
    required this.background,
    required this.foreground,
    required this.mutedForeground,
    required this.primary,
    required this.secondary,
    required this.surface,
    required this.info,
    required this.success,
    required this.warning,
    required this.destructive,
    required this.focusRing,
    required this.barrierColor,
    this.radius = 16,
    this.wobble = RubberWobble.rubber,
    this.alive = true,
    this.texture = RubberTexture.glitter,
    this.finish = RubberFinish.glossy,
    this.gradient = true,
    this.fontFamily,
  });

  /// Light theme: frosted rubber on a soft, tinted page.
  ///
  /// [scheme] picks the colors (the default is [RubberScheme.royal]),
  /// [primary] overrides just the accent rubber, and `gradient: false` makes
  /// every surface a single flat color.
  factory RubberThemeData.light({
    RubberScheme scheme = RubberScheme.royal,
    RubberColor? primary,
    bool gradient = true,
    RubberWobble wobble = RubberWobble.rubber,
    double radius = 16,
    bool alive = true,
    RubberTexture texture = RubberTexture.glitter,
    RubberFinish finish = RubberFinish.glossy,
    String? fontFamily,
  }) {
    final base = _generate(
      scheme.seed,
      scheme.accent,
      Brightness.light,
      primary: scheme.primary,
    );
    return base._finish(
      primary: primary,
      gradient: gradient,
      wobble: wobble,
      radius: radius,
      alive: alive,
      texture: texture,
      finish: finish,
      fontFamily: fontFamily,
    );
  }

  /// Dark theme: glowing rubber on a deep, tinted night page.
  ///
  /// See [RubberThemeData.light] for [scheme], [primary] and [gradient].
  factory RubberThemeData.dark({
    RubberScheme scheme = RubberScheme.royal,
    RubberColor? primary,
    bool gradient = true,
    RubberWobble wobble = RubberWobble.rubber,
    double radius = 16,
    bool alive = true,
    RubberTexture texture = RubberTexture.glitter,
    RubberFinish finish = RubberFinish.glossy,
    String? fontFamily,
  }) {
    final base = _generate(
      scheme.seed,
      scheme.accent,
      Brightness.dark,
      primary: scheme.primary,
    );
    return base._finish(
      primary: primary,
      gradient: gradient,
      wobble: wobble,
      radius: radius,
      alive: alive,
      texture: texture,
      finish: finish,
      fontFamily: fontFamily,
    );
  }

  /// A full theme tinted from your own color: the page, surfaces, secondary
  /// controls, text and focus ring all lean towards [seed], and the primary
  /// rubber is a gradient from [seed] to [accent] (by default a neighbouring
  /// hue). A greyish seed gives a greyish theme.
  factory RubberThemeData.fromSeed(
    Color seed, {
    Color? accent,
    Brightness brightness = Brightness.light,
    bool gradient = true,
    RubberWobble wobble = RubberWobble.rubber,
    double radius = 16,
    bool alive = true,
    RubberTexture texture = RubberTexture.glitter,
    RubberFinish finish = RubberFinish.glossy,
    String? fontFamily,
  }) {
    final hsl = HSLColor.fromColor(seed);
    final to = accent ?? hsl.withHue((hsl.hue + 40) % 360).toColor();
    return _generate(seed, to, brightness)._finish(
      gradient: gradient,
      wobble: wobble,
      radius: radius,
      alive: alive,
      texture: texture,
      finish: finish,
      fontFamily: fontFamily,
    );
  }

  /// Applies the shared options, and flattens every rubber when [gradient] is off.
  RubberThemeData _finish({
    RubberColor? primary,
    required bool gradient,
    required RubberWobble wobble,
    required double radius,
    required bool alive,
    required RubberTexture texture,
    required RubberFinish finish,
    String? fontFamily,
  }) {
    RubberColor fill(RubberColor c) => gradient ? c : c.toSolid();
    return copyWith(
      primary: fill(primary ?? this.primary),
      secondary: fill(secondary),
      surface: fill(surface),
      info: fill(info),
      success: fill(success),
      warning: fill(warning),
      destructive: fill(destructive),
      gradient: gradient,
      wobble: wobble,
      radius: radius,
      alive: alive,
      texture: texture,
      finish: finish,
      fontFamily: fontFamily,
    );
  }

  /// [ink] darkened (on a light [page]) or lightened (on a dark one) until
  /// their contrast ratio reaches [ratio].
  static Color _readable(Color ink, Color page, double ratio) {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      return (la > lb ? la + 0.05 : lb + 0.05) /
          (la > lb ? lb + 0.05 : la + 0.05);
    }

    final lighten = page.computeLuminance() < 0.18;
    var hsl = HSLColor.fromColor(ink);
    for (var i = 0; i < 40 && contrast(hsl.toColor(), page) < ratio; i++) {
      hsl = hsl.withLightness(
        (hsl.lightness + (lighten ? 0.015 : -0.015)).clamp(0.0, 1.0),
      );
    }
    return hsl.toColor();
  }

  /// Derives a whole palette from two colors. [primary] replaces the pastel
  /// accent rubber built from them (schemes pass their exact gradient).
  static RubberThemeData _generate(
    Color seed,
    Color accent,
    Brightness brightness, {
    RubberColor? primary,
  }) {
    final s = HSLColor.fromColor(seed);
    // A grey accent has no hue of its own: borrow the seed's.
    final a = HSLColor.fromColor(accent).saturation < 0.15
        ? s
        : HSLColor.fromColor(accent);
    final h = s.hue;
    // A greyish seed keeps the whole theme greyish.
    final chroma = s.saturation;
    Color tone(double hue, double saturation, double lightness) =>
        HSLColor.fromAHSL(
          1,
          hue % 360,
          (saturation * chroma).clamp(0.0, 1.0),
          lightness.clamp(0.0, 1.0),
        ).toColor();
    Color pastel(HSLColor c, double dh, double lightness) => HSLColor.fromAHSL(
      1,
      (c.hue + dh) % 360,
      c.saturation,
      lightness,
    ).toColor();

    final dark = brightness == Brightness.dark;
    // Yellows and oranges go olive and brown in the dark, so the night page
    // and its surfaces carry less of them.
    final night = dark && h >= 30 && h <= 85 ? 0.5 : 1.0;
    Color shade(double hue, double saturation, double lightness) =>
        tone(hue, saturation * night, lightness);
    final foreground = dark ? tone(h, 1, 0.96) : tone(h, 0.5, 0.15);
    // The accent rubber is the same in both modes: seed, accent, then a
    // lighter step of each, for an iridescent sweep.
    final accentRubber =
        primary ??
        RubberColor(
          colors: [
            pastel(s, 0, 0.8),
            pastel(a, 0, 0.79),
            pastel(s, 22, 0.86),
            pastel(a, -18, 0.84),
          ],
          rim: tone(h, 0.8, 0.97),
          deep: tone(h, 0.55, 0.36),
          on: tone(h, 0.6, 0.14),
        );
    final surface = dark
        ? RubberColor(
            colors: [
              shade(h, 0.4, 0.245),
              shade(h + 22, 0.42, 0.235),
              shade(a.hue, 0.4, 0.25),
              shade(h - 20, 0.4, 0.245),
            ],
            rim: tone(h, 1, 0.86),
            deep: const Color(0xFF000000),
            on: foreground,
          )
        : RubberColor(
            colors: [
              tone(h, 0.8, 0.985),
              tone(h + 25, 0.8, 0.965),
              tone(a.hue, 0.8, 0.97),
              tone(h - 20, 0.8, 0.98),
            ],
            rim: const Color(0xFFFFFFFF),
            deep: tone(h, 0.35, 0.52),
            on: foreground,
            glitter: tone(h, 0.9, 0.8),
          );
    final secondary = dark
        ? RubberColor(
            colors: [
              shade(h, 0.4, 0.34),
              shade(h + 22, 0.42, 0.33),
              shade(a.hue, 0.38, 0.33),
              shade(h - 20, 0.38, 0.34),
            ],
            rim: tone(h, 1, 0.89),
            deep: const Color(0xFF000000),
            on: tone(h, 1, 0.97),
          )
        : RubberColor(
            colors: [
              tone(h, 0.85, 0.92),
              tone(h + 22, 0.85, 0.9),
              tone(a.hue, 0.85, 0.93),
              tone(h - 18, 0.85, 0.93),
            ],
            rim: const Color(0xFFFFFFFF),
            deep: tone(h, 0.35, 0.46),
            on: tone(h, 0.5, 0.2),
          );
    final background = dark ? shade(h, 0.37, 0.065) : tone(h, 0.45, 0.955);
    return RubberThemeData(
      brightness: brightness,
      background: background,
      foreground: foreground,
      // Yellows and greens look lighter at the same lightness, so step the
      // muted ink until it still reads against the page.
      mutedForeground: _readable(
        dark ? tone(h, 0.27, 0.68) : tone(h, 0.2, 0.46),
        background,
        4.8,
      ),
      primary: accentRubber,
      secondary: secondary,
      surface: surface,
      info: RubberColor.ocean,
      success: RubberColor.lime,
      warning: RubberColor.honey,
      destructive: RubberColor.cherry,
      focusRing: dark ? tone(h, 1, 0.83) : tone(h, 1, 0.74),
      barrierColor: dark
          ? tone(h, 0.4, 0.03).withValues(alpha: 0.65)
          : foreground.withValues(alpha: 0.35),
    );
  }

  static final RubberThemeData fallback = RubberThemeData.light();

  final Brightness brightness;
  final Color background;
  final Color foreground;
  final Color mutedForeground;

  /// Main accent rubber (primary actions).
  final RubberColor primary;

  /// Quiet rubber for secondary actions.
  final RubberColor secondary;

  /// Large containers: accordion items, dialogs, cards.
  final RubberColor surface;

  final RubberColor info;
  final RubberColor success;
  final RubberColor warning;
  final RubberColor destructive;

  final Color focusRing;
  final Color barrierColor;

  /// Default corner radius of rubber surfaces.
  final double radius;

  /// Spring constants used by every surface.
  final RubberWobble wobble;

  /// Whether surfaces animate on their own (glitter twinkle, holographic
  /// sheen drift). Interaction physics run either way.
  final bool alive;

  /// Pattern painted inside surfaces by default (glitter, bubbles, ...).
  final RubberTexture texture;

  /// How shiny surfaces are by default: glossy, satin or matte.
  final RubberFinish finish;

  /// Whether rubber shows its color gradient. When false every surface is one
  /// flat color, including colors given to a single component.
  final bool gradient;

  /// [color] the way this theme paints it: flattened when [gradient] is off.
  RubberColor resolve(RubberColor color) => gradient ? color : color.toSolid();

  final String? fontFamily;

  /// In dark mode the rubber glows instead of casting a dark shadow.
  bool get glow => brightness == Brightness.dark;

  TextStyle get textStyle => TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 1.45,
    color: foreground,
    fontWeight: FontWeight.w400,
    decoration: TextDecoration.none,
  );

  RubberTypography get typography => RubberTypography._(this);

  RubberThemeData copyWith({
    Brightness? brightness,
    Color? background,
    Color? foreground,
    Color? mutedForeground,
    RubberColor? primary,
    RubberColor? secondary,
    RubberColor? surface,
    RubberColor? info,
    RubberColor? success,
    RubberColor? warning,
    RubberColor? destructive,
    Color? focusRing,
    Color? barrierColor,
    double? radius,
    RubberWobble? wobble,
    bool? alive,
    RubberTexture? texture,
    RubberFinish? finish,
    bool? gradient,
    String? fontFamily,
  }) {
    return RubberThemeData(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      foreground: foreground ?? this.foreground,
      mutedForeground: mutedForeground ?? this.mutedForeground,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      surface: surface ?? this.surface,
      info: info ?? this.info,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      destructive: destructive ?? this.destructive,
      focusRing: focusRing ?? this.focusRing,
      barrierColor: barrierColor ?? this.barrierColor,
      radius: radius ?? this.radius,
      wobble: wobble ?? this.wobble,
      alive: alive ?? this.alive,
      texture: texture ?? this.texture,
      finish: finish ?? this.finish,
      gradient: gradient ?? this.gradient,
      fontFamily: fontFamily ?? this.fontFamily,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RubberThemeData &&
      other.brightness == brightness &&
      other.background == background &&
      other.foreground == foreground &&
      other.mutedForeground == mutedForeground &&
      other.primary == primary &&
      other.secondary == secondary &&
      other.surface == surface &&
      other.info == info &&
      other.success == success &&
      other.warning == warning &&
      other.destructive == destructive &&
      other.focusRing == focusRing &&
      other.barrierColor == barrierColor &&
      other.radius == radius &&
      other.wobble == wobble &&
      other.alive == alive &&
      other.texture == texture &&
      other.finish == finish &&
      other.gradient == gradient &&
      other.fontFamily == fontFamily;

  @override
  int get hashCode => Object.hash(
    brightness,
    background,
    foreground,
    mutedForeground,
    primary,
    secondary,
    surface,
    info,
    success,
    warning,
    destructive,
    focusRing,
    barrierColor,
    radius,
    wobble,
    alive,
    Object.hash(texture, finish, gradient),
    fontFamily,
  );
}

/// Basic text styles derived from a [RubberThemeData].
class RubberTypography {
  const RubberTypography._(this._t);
  final RubberThemeData _t;

  TextStyle get _base => _t.textStyle;

  TextStyle get h1 => _base.copyWith(
    fontSize: 40,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
  );
  TextStyle get h2 => _base.copyWith(
    fontSize: 28,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );
  TextStyle get h3 => _base.copyWith(
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );
  TextStyle get h4 =>
      _base.copyWith(fontSize: 18, height: 1.3, fontWeight: FontWeight.w700);
  TextStyle get lead =>
      _base.copyWith(fontSize: 17, height: 1.5, color: _t.mutedForeground);
  TextStyle get body => _base;
  TextStyle get large =>
      _base.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
  TextStyle get small =>
      _base.copyWith(fontSize: 12.5, fontWeight: FontWeight.w500, height: 1.3);
  TextStyle get muted => _base.copyWith(color: _t.mutedForeground);
}

/// Provides a [RubberThemeData] to the widgets below it.
class RubberTheme extends InheritedTheme {
  const RubberTheme({super.key, required this.data, required super.child});

  final RubberThemeData data;

  static RubberThemeData of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<RubberTheme>()?.data ??
        RubberThemeData.fallback;
  }

  @override
  Widget wrap(BuildContext context, Widget child) =>
      RubberTheme(data: data, child: child);

  @override
  bool updateShouldNotify(RubberTheme oldWidget) => data != oldWidget.data;
}
