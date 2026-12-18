import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_surface.dart';

/// Displays content within a desired ratio, framed in wobbly rubber.
///
/// The child is clipped to the rubber outline (so images get the glossy
/// finish on top). When [ratio] changes, the frame springs to the new shape
/// and wobbles into place.
class RubberAspectRatio extends StatefulWidget {
  const RubberAspectRatio({
    super.key,
    required this.ratio,
    this.child,
    this.color,
    this.borderRadius,
    this.morph = true,
    this.interactive = true,
    this.texture = RubberTexture.none,
    this.finish,
    this.elevation = 1,
  }) : assert(ratio > 0);

  /// Width / height, e.g. `16 / 9`.
  final double ratio;
  final Widget? child;

  /// Rubber material, visible where the child is transparent.
  final RubberColor? color;
  final double? borderRadius;

  /// Spring to a new ratio instead of jumping.
  final bool morph;
  final bool interactive;

  /// Pattern inside the frame (only visible where the child is transparent).
  final RubberTexture texture;
  final RubberFinish? finish;
  final double elevation;

  @override
  State<RubberAspectRatio> createState() => _RubberAspectRatioState();
}

class _RubberAspectRatioState extends State<RubberAspectRatio>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 170,
    damping: 11,
  );

  late final AnimationController _ratio = AnimationController.unbounded(
    vsync: this,
    value: widget.ratio,
  );
  final RubberController _rubber = RubberController();

  @override
  void didUpdateWidget(RubberAspectRatio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ratio != widget.ratio) {
      if (widget.morph) {
        _ratio.animateWith(
          SpringSimulation(
            _spring,
            _ratio.value,
            widget.ratio,
            _ratio.velocity,
            snapToEnd: true,
          ),
        );
        _rubber.jiggle(0.75);
      } else {
        _ratio.value = widget.ratio;
      }
    }
  }

  @override
  void dispose() {
    _ratio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ratio,
      builder: (context, child) =>
          AspectRatio(aspectRatio: math.max(0.05, _ratio.value), child: child),
      child: RubberBody(
        controller: _rubber,
        color: widget.color,
        borderRadius: widget.borderRadius,
        clipChild: true,
        texture: widget.texture,
        finish: widget.finish,
        interactive: widget.interactive,
        elevation: widget.elevation,
        child: SizedBox.expand(child: widget.child),
      ),
    );
  }
}
