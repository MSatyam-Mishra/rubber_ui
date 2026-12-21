import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';
import 'package:rubber_ui_example/gallery.dart' show bubblyGlitter, heartsTexture;

/// A texture the site can switch to, with its name and the Dart expression
/// that selects it (shown in the theme code).
typedef TextureChoice = ({String name, RubberTexture texture, String code});

/// Built-in textures plus two custom ones from the example gallery.
final List<TextureChoice> textureChoices = [
  for (final (name, texture) in RubberTexture.builtIns)
    (name: name, texture: texture, code: 'RubberTexture.${name.toLowerCase()}'),
  (name: 'Hearts', texture: heartsTexture, code: 'heartsTexture /* RubberTexture.custom */'),
  (name: 'Bubbly glitter', texture: bubblyGlitter, code: 'bubblyGlitter /* RubberTexture.layered */'),
];

typedef WobbleChoice = ({String name, RubberWobble wobble, String code});

const List<WobbleChoice> wobbleChoices = [
  (name: 'Firm', wobble: RubberWobble.firm, code: 'RubberWobble.firm'),
  (name: 'Rubber', wobble: RubberWobble.rubber, code: 'RubberWobble.rubber'),
  (name: 'Jelly', wobble: RubberWobble.jelly, code: 'RubberWobble.jelly'),
];

String finishLabel(RubberFinish f) => switch (f) {
  RubberFinish.glossy => 'Glossy',
  RubberFinish.satin => 'Satin',
  RubberFinish.matte => 'Matte',
};

/// Everything the theme controls in the top bar change. The defaults are the
/// look the site opens with: light Steel with glitter, matte and jelly.
@immutable
class DocsSettings {
  const DocsSettings({
    this.dark = false,
    this.scheme = RubberScheme.steel,
    this.texture = 0,
    this.finish = RubberFinish.matte,
    this.wobble = 2,
    this.gradient = true,
    this.alive = true,
    this.radius = 16,
  });

  final bool dark;
  final RubberScheme scheme;

  /// Index into [textureChoices].
  final int texture;
  final RubberFinish finish;

  /// Index into [wobbleChoices].
  final int wobble;
  final bool gradient;
  final bool alive;
  final double radius;

  TextureChoice get textureChoice => textureChoices[texture.clamp(0, textureChoices.length - 1)];
  WobbleChoice get wobbleChoice => wobbleChoices[wobble.clamp(0, wobbleChoices.length - 1)];

  RubberThemeData get theme {
    final wobble = wobbleChoice.wobble;
    final texture = textureChoice.texture;
    return dark
        ? RubberThemeData.dark(
            scheme: scheme,
            gradient: gradient,
            wobble: wobble,
            radius: radius,
            alive: alive,
            texture: texture,
            finish: finish,
          )
        : RubberThemeData.light(
            scheme: scheme,
            gradient: gradient,
            wobble: wobble,
            radius: radius,
            alive: alive,
            texture: texture,
            finish: finish,
          );
  }

  /// The theme as code, for the "Copy theme" button. It leaves out what is
  /// already the default in the package (not the default of this site).
  String get themeCode {
    final args = <String>[
      if (scheme != RubberScheme.royal) 'scheme: RubberScheme.${scheme.name}',
      if (!gradient) 'gradient: false',
      if (wobble != 1) 'wobble: ${wobbleChoice.code}',
      if (radius != 16) 'radius: ${radius.round()}',
      if (!alive) 'alive: false',
      if (texture != 0) 'texture: ${textureChoice.code}',
      if (finish != RubberFinish.glossy) 'finish: RubberFinish.${finish.name}',
    ];
    final ctor = dark ? 'RubberThemeData.dark' : 'RubberThemeData.light';
    if (args.isEmpty) return '$ctor()';
    return '$ctor(\n${args.map((a) => '  $a,').join('\n')}\n)';
  }

  DocsSettings copyWith({
    bool? dark,
    RubberScheme? scheme,
    int? texture,
    RubberFinish? finish,
    int? wobble,
    bool? gradient,
    bool? alive,
    double? radius,
  }) {
    return DocsSettings(
      dark: dark ?? this.dark,
      scheme: scheme ?? this.scheme,
      texture: texture ?? this.texture,
      finish: finish ?? this.finish,
      wobble: wobble ?? this.wobble,
      gradient: gradient ?? this.gradient,
      alive: alive ?? this.alive,
      radius: radius ?? this.radius,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DocsSettings &&
      other.dark == dark &&
      other.scheme == scheme &&
      other.texture == texture &&
      other.finish == finish &&
      other.wobble == wobble &&
      other.gradient == gradient &&
      other.alive == alive &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(dark, scheme, texture, finish, wobble, gradient, alive, radius);
}

/// Gives every page read/write access to the site's [DocsSettings].
class DocsSettingsScope extends InheritedWidget {
  const DocsSettingsScope({super.key, required this.settings, required this.onChanged, required super.child});

  final DocsSettings settings;
  final ValueChanged<DocsSettings> onChanged;

  static DocsSettingsScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<DocsSettingsScope>();
    assert(scope != null, 'No DocsSettingsScope above this widget.');
    return scope!;
  }

  /// Applies [update] to the current settings.
  void update(DocsSettings Function(DocsSettings s) update) => onChanged(update(settings));

  @override
  bool updateShouldNotify(DocsSettingsScope oldWidget) => oldWidget.settings != settings;
}
