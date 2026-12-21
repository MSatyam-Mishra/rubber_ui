/// Opacity that costs nothing when there is nothing to fade (internal).
library;

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Like [Opacity], but takes part in painting only while it is partly
/// see-through.
///
/// A plain [Opacity] keeps a compositing layer even at 1, and splits the
/// drawing around it into more layers. Every layer takes time on every frame,
/// above all on the web, and most components sit at full opacity.
class RubberFade extends Opacity {
  const RubberFade({super.key, required super.opacity, super.child});

  @override
  RenderOpacity createRenderObject(BuildContext context) => _RenderFade(
    opacity: opacity,
    alwaysIncludeSemantics: alwaysIncludeSemantics,
  );
}

class _RenderFade extends RenderOpacity {
  _RenderFade({super.opacity, super.alwaysIncludeSemantics});

  @override
  bool get alwaysNeedsCompositing =>
      super.alwaysNeedsCompositing &&
      ui.Color.getAlphaFromOpacity(opacity) < 255;
}

/// Like [AnimatedOpacity], built on [RubberFade].
class RubberAnimatedFade extends ImplicitlyAnimatedWidget {
  const RubberAnimatedFade({
    super.key,
    required this.opacity,
    required super.duration,
    super.curve,
    this.child,
  });

  final double opacity;
  final Widget? child;

  @override
  AnimatedWidgetBaseState<RubberAnimatedFade> createState() =>
      _RubberAnimatedFadeState();
}

class _RubberAnimatedFadeState
    extends AnimatedWidgetBaseState<RubberAnimatedFade> {
  Tween<double>? _opacity;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _opacity = visitor(
      _opacity,
      widget.opacity,
      (value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) => RubberFade(
    opacity: _opacity!.evaluate(animation).clamp(0.0, 1.0),
    child: widget.child,
  );
}
