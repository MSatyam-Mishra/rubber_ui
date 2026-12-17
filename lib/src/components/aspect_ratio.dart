import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../foundation/slime_body.dart';
import '../foundation/slime_color.dart';

/// Displays content within a desired ratio, framed in wobbly rubber.
///
/// The child is clipped to the rubber outline (so images get the glossy
/// finish on top). When [ratio] changes, the frame springs to the new shape
/// and wobbles into place.
class SlimeAspectRatio extends StatefulWidget {
  const SlimeAspectRatio({
    super.key,
    required this.ratio,
    this.child,
    this.color,
    this.borderRadius,
    this.morph = true,
    this.interactive = true,
    this.glitter = false,
    this.elevation = 1,
  }) : assert(ratio > 0);

  /// Width / height, e.g. `16 / 9`.
  final double ratio;
  final Widget? child;

  /// Rubber material, visible where the child is transparent.
  final SlimeColor? color;
  final double? borderRadius;

  /// Spring to a new ratio instead of jumping.
  final bool morph;
  final bool interactive;
  final bool glitter;
  final double elevation;

  @override
  State<SlimeAspectRatio> createState() => _SlimeAspectRatioState();
}

class _SlimeAspectRatioState extends State<SlimeAspectRatio> with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(mass: 1, stiffness: 170, damping: 15);

  late final AnimationController _ratio = AnimationController.unbounded(vsync: this, value: widget.ratio);
  final SlimeController _slime = SlimeController();

  @override
  void didUpdateWidget(SlimeAspectRatio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ratio != widget.ratio) {
      if (widget.morph) {
        _ratio.animateWith(SpringSimulation(_spring, _ratio.value, widget.ratio, _ratio.velocity, snapToEnd: true));
        _slime.jiggle(0.5);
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
      builder: (context, child) => AspectRatio(aspectRatio: math.max(0.05, _ratio.value), child: child),
      child: SlimeBody(
        controller: _slime,
        color: widget.color,
        borderRadius: widget.borderRadius,
        clipChild: true,
        glitter: widget.glitter,
        interactive: widget.interactive,
        elevation: widget.elevation,
        child: SizedBox.expand(child: widget.child),
      ),
    );
  }
}
