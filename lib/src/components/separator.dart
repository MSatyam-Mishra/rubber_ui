import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_theme.dart';

/// A groove pressed into the page that separates content.
///
/// It behaves like a taut rubber cord: run the pointer across it and it
/// wobbles where you crossed it.
class RubberSeparator extends StatefulWidget {
  const RubberSeparator({
    super.key,
    this.axis = Axis.horizontal,
    this.margin = 0,
    this.label,
    this.interactive = true,
    this.color,
  });

  /// Vertical separators fill the available height (put them in a sized
  /// box or an [IntrinsicHeight] row).
  final Axis axis;

  /// Empty space on both sides of the groove.
  final double margin;

  /// Optional content in the middle of a horizontal separator ("OR").
  final Widget? label;
  final bool interactive;

  /// Groove shadow color. Defaults to one derived from the theme.
  final Color? color;

  @override
  State<RubberSeparator> createState() => _RubberSeparatorState();
}

class _RubberSeparatorState extends State<RubberSeparator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  double _pluckAt = 0.5;
  double _direction = 1;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pluck(Offset local, Size size, Offset delta) {
    if (_c.isAnimating && _c.value < 0.25) return;
    final horizontal = widget.axis == Axis.horizontal;
    _pluckAt = horizontal
        ? local.dx / math.max(1, size.width)
        : local.dy / math.max(1, size.height);
    final d = horizontal ? delta.dy : delta.dx;
    _direction = d == 0 ? 1 : d.sign;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final horizontal = widget.axis == Axis.horizontal;
    Widget groove = CustomPaint(
      painter: _GroovePainter(
        anim: _c,
        axis: widget.axis,
        pluckAt: () => _pluckAt,
        direction: () => _direction,
        shade:
            widget.color ??
            (theme.glow
                ? const Color(0xB3000000)
                : theme.surface.deep.withValues(alpha: 0.3)),
        light: theme.glow
            ? theme.surface.rim.withValues(alpha: 0.14)
            : const Color(0xE6FFFFFF),
      ),
      child: horizontal
          ? const SizedBox(height: 10, width: double.infinity)
          : const SizedBox(width: 10, height: double.infinity),
    );
    if (widget.interactive) {
      final line = groove;
      // A Builder (not LayoutBuilder) so intrinsic sizing still works.
      groove = Builder(
        builder: (context) => MouseRegion(
          onEnter: (e) {
            final box = context.findRenderObject();
            if (box is RenderBox && box.hasSize) {
              _pluck(e.localPosition, box.size, e.delta);
            }
          },
          child: line,
        ),
      );
    }
    if (horizontal && widget.label != null) {
      groove = Row(
        children: [
          Expanded(child: groove),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DefaultTextStyle.merge(
              style: theme.typography.small.copyWith(
                color: theme.mutedForeground,
                letterSpacing: 0.6,
              ),
              child: widget.label!,
            ),
          ),
          Expanded(child: groove),
        ],
      );
    }
    final pad = widget.margin;
    return Semantics(
      container: true,
      child: Padding(
        padding: horizontal
            ? EdgeInsets.symmetric(vertical: pad)
            : EdgeInsets.symmetric(horizontal: pad),
        child: groove,
      ),
    );
  }
}

class _GroovePainter extends CustomPainter {
  _GroovePainter({
    required this.anim,
    required this.axis,
    required this.pluckAt,
    required this.direction,
    required this.shade,
    required this.light,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final Axis axis;
  final double Function() pluckAt;
  final double Function() direction;
  final Color shade;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final horizontal = axis == Axis.horizontal;
    final length = horizontal ? size.width : size.height;
    final mid = horizontal ? size.height / 2 : size.width / 2;
    if (length <= 0) return;
    final t = anim.value;
    final ringing = anim.isAnimating;
    final amp = ringing
        ? 3.2 * direction() * math.exp(-4.5 * t) * math.cos(t * 30) * (1 - t)
        : 0.0;
    final at = pluckAt() * length;
    final sigma = math.min(90.0, length * 0.3);

    Path line(double offset) {
      final p = Path();
      final steps = math.max(2, (length / 6).ceil());
      for (var i = 0; i <= steps; i++) {
        final s = length * i / steps;
        final bump = amp * math.exp(-math.pow((s - at) / sigma, 2));
        final o = mid + offset + bump;
        final pt = horizontal ? Offset(s, o) : Offset(o, s);
        if (i == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      return p;
    }

    final shader = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6
      ..color = shade;
    final highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.1
      ..color = light;
    canvas.drawPath(line(-0.4), shader);
    canvas.drawPath(line(1.3), highlight);
  }

  @override
  bool shouldRepaint(_GroovePainter old) =>
      old.shade != shade || old.light != light || old.axis != axis;
}
