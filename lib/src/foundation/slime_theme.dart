import 'package:flutter/widgets.dart';

import 'slime_color.dart';
import 'slime_physics.dart';
import 'slime_surface.dart';

/// Visual + physical configuration for every Slime UI widget below it.
@immutable
class SlimeThemeData {
  const SlimeThemeData({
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
    this.wobble = SlimeWobble.rubber,
    this.alive = true,
    this.texture = SlimeTexture.glitter,
    this.finish = SlimeFinish.glossy,
    this.fontFamily,
  });

  /// Light theme: frosted holographic rubber on a soft lavender page.
  factory SlimeThemeData.light({
    SlimeColor primary = SlimeColor.holo,
    SlimeWobble wobble = SlimeWobble.rubber,
    double radius = 16,
    bool alive = true,
    SlimeTexture texture = SlimeTexture.glitter,
    SlimeFinish finish = SlimeFinish.glossy,
    String? fontFamily,
  }) {
    return SlimeThemeData(
      brightness: Brightness.light,
      background: const Color(0xFFF2F0FA),
      foreground: const Color(0xFF1B1640),
      mutedForeground: const Color(0xFF6A6590),
      primary: primary,
      secondary: SlimeColor.lilac,
      surface: SlimeColor.frost,
      info: SlimeColor.ocean,
      success: SlimeColor.lime,
      warning: SlimeColor.honey,
      destructive: SlimeColor.cherry,
      focusRing: const Color(0xFF8C7CFF),
      barrierColor: const Color(0x591B1640),
      radius: radius,
      wobble: wobble,
      alive: alive,
      texture: texture,
      finish: finish,
      fontFamily: fontFamily,
    );
  }

  /// Dark theme: glowing holographic rubber on a deep night page.
  factory SlimeThemeData.dark({
    SlimeColor primary = SlimeColor.holo,
    SlimeWobble wobble = SlimeWobble.rubber,
    double radius = 16,
    bool alive = true,
    SlimeTexture texture = SlimeTexture.glitter,
    SlimeFinish finish = SlimeFinish.glossy,
    String? fontFamily,
  }) {
    return SlimeThemeData(
      brightness: Brightness.dark,
      background: const Color(0xFF0D0B18),
      foreground: const Color(0xFFEDEAFF),
      mutedForeground: const Color(0xFF9C97C2),
      primary: primary,
      secondary: SlimeColor.dusk,
      surface: SlimeColor.nebula,
      info: SlimeColor.ocean,
      success: SlimeColor.lime,
      warning: SlimeColor.honey,
      destructive: SlimeColor.cherry,
      focusRing: const Color(0xFFB4A8FF),
      barrierColor: const Color(0xA605040D),
      radius: radius,
      wobble: wobble,
      alive: alive,
      texture: texture,
      finish: finish,
      fontFamily: fontFamily,
    );
  }

  static final SlimeThemeData fallback = SlimeThemeData.light();

  final Brightness brightness;
  final Color background;
  final Color foreground;
  final Color mutedForeground;

  /// Main accent rubber (primary actions).
  final SlimeColor primary;

  /// Quiet rubber for secondary actions.
  final SlimeColor secondary;

  /// Large containers: accordion items, dialogs, cards.
  final SlimeColor surface;

  final SlimeColor info;
  final SlimeColor success;
  final SlimeColor warning;
  final SlimeColor destructive;

  final Color focusRing;
  final Color barrierColor;

  /// Default corner radius of rubber surfaces.
  final double radius;

  /// Spring constants used by every surface.
  final SlimeWobble wobble;

  /// Whether surfaces animate on their own (glitter twinkle, holographic
  /// sheen drift). Interaction physics run either way.
  final bool alive;

  /// Pattern painted inside surfaces by default (glitter, bubbles, ...).
  final SlimeTexture texture;

  /// How shiny surfaces are by default: glossy, satin or matte.
  final SlimeFinish finish;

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

  SlimeTypography get typography => SlimeTypography._(this);

  SlimeThemeData copyWith({
    Brightness? brightness,
    Color? background,
    Color? foreground,
    Color? mutedForeground,
    SlimeColor? primary,
    SlimeColor? secondary,
    SlimeColor? surface,
    SlimeColor? info,
    SlimeColor? success,
    SlimeColor? warning,
    SlimeColor? destructive,
    Color? focusRing,
    Color? barrierColor,
    double? radius,
    SlimeWobble? wobble,
    bool? alive,
    SlimeTexture? texture,
    SlimeFinish? finish,
    String? fontFamily,
  }) {
    return SlimeThemeData(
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
      fontFamily: fontFamily ?? this.fontFamily,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SlimeThemeData &&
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
      other.fontFamily == fontFamily;

  @override
  int get hashCode => Object.hash(brightness, background, foreground, mutedForeground, primary, secondary, surface, info,
      success, warning, destructive, focusRing, barrierColor, radius, wobble, alive, Object.hash(texture, finish), fontFamily);
}

/// Basic text styles derived from a [SlimeThemeData].
class SlimeTypography {
  const SlimeTypography._(this._t);
  final SlimeThemeData _t;

  TextStyle get _base => _t.textStyle;

  TextStyle get h1 => _base.copyWith(fontSize: 40, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -1.0);
  TextStyle get h2 => _base.copyWith(fontSize: 28, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.5);
  TextStyle get h3 => _base.copyWith(fontSize: 22, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.3);
  TextStyle get h4 => _base.copyWith(fontSize: 18, height: 1.3, fontWeight: FontWeight.w700);
  TextStyle get lead => _base.copyWith(fontSize: 17, height: 1.5, color: _t.mutedForeground);
  TextStyle get body => _base;
  TextStyle get large => _base.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
  TextStyle get small => _base.copyWith(fontSize: 12.5, fontWeight: FontWeight.w500, height: 1.3);
  TextStyle get muted => _base.copyWith(color: _t.mutedForeground);
}

/// Provides a [SlimeThemeData] to the widgets below it.
class SlimeTheme extends InheritedTheme {
  const SlimeTheme({super.key, required this.data, required super.child});

  final SlimeThemeData data;

  static SlimeThemeData of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SlimeTheme>()?.data ?? SlimeThemeData.fallback;
  }

  @override
  Widget wrap(BuildContext context, Widget child) => SlimeTheme(data: data, child: child);

  @override
  bool updateShouldNotify(SlimeTheme oldWidget) => data != oldWidget.data;
}
