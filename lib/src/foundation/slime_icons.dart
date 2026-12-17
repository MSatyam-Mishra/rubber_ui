import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Built-in stroke icons, drawn with paths (no icon font, no Material).
enum SlimeIcons {
  chevronDown,
  chevronRight,
  info,
  circleCheck,
  triangleAlert,
  circleAlert,
  terminal,
  close,
  check,
  user,
  sparkles,
  sun,
  moon,
  trash,
}

/// Draws one of [SlimeIcons]. Color and size come from [IconTheme] unless given.
class SlimeIcon extends StatelessWidget {
  const SlimeIcon(this.icon, {super.key, this.size, this.color, this.strokeWidth = 2, this.semanticLabel});

  final SlimeIcons icon;
  final double? size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final s = size ?? iconTheme.size ?? 20;
    final c = color ?? iconTheme.color ?? DefaultTextStyle.of(context).style.color ?? const Color(0xFF000000);
    final paint = CustomPaint(size: Size.square(s), painter: _SlimeIconPainter(icon, c, strokeWidth));
    if (semanticLabel == null) return ExcludeSemantics(child: paint);
    return Semantics(label: semanticLabel, child: paint);
  }
}

class _SlimeIconPainter extends CustomPainter {
  _SlimeIconPainter(this.icon, this.color, this.strokeWidth);

  final SlimeIcons icon;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    void line(List<Offset> pts) {
      final p = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final o in pts.skip(1)) {
        p.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(p, stroke);
    }

    void dot(double x, double y) => canvas.drawCircle(Offset(x, y), strokeWidth * 0.62, fill);

    switch (icon) {
      case SlimeIcons.chevronDown:
        line(const [Offset(6, 9), Offset(12, 15), Offset(18, 9)]);
      case SlimeIcons.chevronRight:
        line(const [Offset(9, 6), Offset(15, 12), Offset(9, 18)]);
      case SlimeIcons.info:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        line(const [Offset(12, 16), Offset(12, 11.5)]);
        dot(12, 8);
      case SlimeIcons.circleCheck:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        line(const [Offset(8.5, 12.2), Offset(11, 14.7), Offset(15.8, 9.6)]);
      case SlimeIcons.triangleAlert:
        final p = Path()
          ..moveTo(10.29, 3.86)
          ..lineTo(1.82, 18)
          ..arcToPoint(const Offset(3.53, 21), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(20.47, 21)
          ..arcToPoint(const Offset(22.18, 18), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(13.71, 3.86)
          ..arcToPoint(const Offset(10.29, 3.86), radius: const Radius.circular(2), clockwise: false)
          ..close();
        canvas.drawPath(p, stroke);
        line(const [Offset(12, 9), Offset(12, 13)]);
        dot(12, 17);
      case SlimeIcons.circleAlert:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        line(const [Offset(12, 7.5), Offset(12, 12.5)]);
        dot(12, 16.2);
      case SlimeIcons.terminal:
        line(const [Offset(4, 17), Offset(10, 11), Offset(4, 5)]);
        line(const [Offset(12, 19), Offset(20, 19)]);
      case SlimeIcons.close:
        line(const [Offset(18, 6), Offset(6, 18)]);
        line(const [Offset(6, 6), Offset(18, 18)]);
      case SlimeIcons.check:
        line(const [Offset(20, 6), Offset(9, 17), Offset(4, 12)]);
      case SlimeIcons.user:
        canvas.drawCircle(const Offset(12, 7.5), 4, stroke);
        final p = Path()
          ..moveTo(4.5, 21)
          ..lineTo(4.5, 19.5)
          ..cubicTo(4.5, 16.5, 7, 14.5, 9.5, 14.5)
          ..lineTo(14.5, 14.5)
          ..cubicTo(17, 14.5, 19.5, 16.5, 19.5, 19.5)
          ..lineTo(19.5, 21);
        canvas.drawPath(p, stroke);
      case SlimeIcons.sparkles:
        final p = Path()
          ..moveTo(10, 3)
          ..quadraticBezierTo(11, 10, 17, 11)
          ..quadraticBezierTo(11, 12, 10, 19)
          ..quadraticBezierTo(9, 12, 3, 11)
          ..quadraticBezierTo(9, 10, 10, 3)
          ..close();
        canvas.drawPath(p, stroke);
        line(const [Offset(19, 3), Offset(19, 7)]);
        line(const [Offset(17, 5), Offset(21, 5)]);
        line(const [Offset(19.5, 17), Offset(19.5, 21)]);
        line(const [Offset(17.5, 19), Offset(21.5, 19)]);
      case SlimeIcons.sun:
        canvas.drawCircle(const Offset(12, 12), 4, stroke);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final d = Offset(math.cos(a), math.sin(a));
          line([const Offset(12, 12) + d * 7.5, const Offset(12, 12) + d * 9.5]);
        }
      case SlimeIcons.moon:
        final p = Path()
          ..moveTo(12, 3)
          ..arcToPoint(const Offset(21, 12), radius: const Radius.circular(6.5), clockwise: false)
          ..arcToPoint(const Offset(12, 3), radius: const Radius.circular(9), largeArc: true, clockwise: true)
          ..close();
        canvas.drawPath(p, stroke);
      case SlimeIcons.trash:
        line(const [Offset(3, 6), Offset(21, 6)]);
        final p = Path()
          ..moveTo(19, 6)
          ..lineTo(18, 20)
          ..arcToPoint(const Offset(16, 22), radius: const Radius.circular(2))
          ..lineTo(8, 22)
          ..arcToPoint(const Offset(6, 20), radius: const Radius.circular(2))
          ..lineTo(5, 6);
        canvas.drawPath(p, stroke);
        line(const [Offset(8, 6), Offset(8, 4), Offset(10, 2), Offset(14, 2), Offset(16, 4), Offset(16, 6)]);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SlimeIconPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}
