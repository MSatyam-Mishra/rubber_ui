import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_fade.dart';

/// Builds the always-visible part of a [RubberCollapsible]. Call [toggle]
/// from a button to open or close the content.
typedef RubberCollapsibleBuilder = Widget Function(
  BuildContext context,
  bool open,
  VoidCallback toggle,
);

/// A section that shows and hides its [child].
///
/// The trigger is built by the caller ([builder]). The content springs open
/// with a rubbery overshoot and jiggles: it stretches downward while it
/// grows fast and squashes as it settles, then wobbles into place.
///
/// Uncontrolled by default (starting at [initiallyOpen]); pass [open] and
/// [onOpenChanged] to control it. It takes the available width, and hidden
/// content leaves the focus order and the semantics tree.
class RubberCollapsible extends StatefulWidget {
  const RubberCollapsible({
    super.key,
    required this.builder,
    required this.child,
    this.open,
    this.onOpenChanged,
    this.initiallyOpen = false,
    this.gap = 0,
  });

  /// Builds the trigger area (always visible, above the content).
  final RubberCollapsibleBuilder builder;

  /// The collapsible content.
  final Widget child;

  /// Whether the content is shown (controlled mode). When non-null,
  /// [onOpenChanged] must update it.
  final bool? open;

  /// Called with the requested state whenever the trigger toggles.
  final ValueChanged<bool>? onOpenChanged;

  /// Initial state in uncontrolled mode.
  final bool initiallyOpen;

  /// Space between the trigger area and the content (only while open).
  final double gap;

  @override
  State<RubberCollapsible> createState() => _RubberCollapsibleState();
}

class _RubberCollapsibleState extends State<RubberCollapsible>
    with SingleTickerProviderStateMixin {
  static const _openSpring = SpringDescription(
    mass: 1,
    stiffness: 240,
    damping: 13,
  );
  static const _closeSpring = SpringDescription(
    mass: 1,
    stiffness: 320,
    damping: 30,
  );

  late bool _uncontrolled = widget.initiallyOpen;
  late final AnimationController _c = AnimationController.unbounded(
    vsync: this,
    value: _isOpen ? 1 : 0,
  );

  bool get _isOpen => widget.open ?? _uncontrolled;

  void _toggle() {
    final next = !_isOpen;
    if (widget.open == null) {
      setState(() => _uncontrolled = next);
      _animate(next);
    }
    widget.onOpenChanged?.call(next);
  }

  @override
  void didUpdateWidget(RubberCollapsible oldWidget) {
    super.didUpdateWidget(oldWidget);
    final was = oldWidget.open ?? _uncontrolled;
    if (widget.open != null && widget.open != was) _animate(widget.open!);
  }

  void _animate(bool open) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _c.value = open ? 1 : 0;
      return;
    }
    _c.animateWith(
      SpringSimulation(
        open ? _openSpring : _closeSpring,
        _c.value,
        open ? 1 : 0,
        _c.velocity,
        snapToEnd: true,
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final open = _isOpen;
    final content = AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final v = _c.value;
        if (v <= 0.002) return const SizedBox.shrink();
        // Jelly: stretch downward while growing fast, squash while the
        // spring overshoots and pulls back.
        final stretch = (_c.velocity * 0.018).clamp(-0.06, 0.08);
        return ClipRect(
          clipBehavior: v >= 0.999 && v <= 1.001 ? Clip.none : Clip.hardEdge,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: v.clamp(0.0, 1.3),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.only(top: widget.gap),
              child: RubberFade(
                opacity: v.clamp(0.0, 1.0),
                child: Transform(
                  alignment: Alignment.topCenter,
                  transform: Matrix4.diagonal3Values(
                    1 - stretch * 0.3,
                    1 + stretch,
                    1,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: open,
          child: widget.builder(context, open, _toggle),
        ),
        // Hidden content leaves the focus order and the semantics tree.
        content,
      ],
    );
  }
}
