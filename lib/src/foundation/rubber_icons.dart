import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Built-in stroke icons, drawn with paths (no icon font, no Material).
enum RubberIcons {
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
  chevronUp,
  chevronLeft,
  chevronsUpDown,
  chevronsLeft,
  chevronsRight,
  arrowLeft,
  arrowRight,
  arrowUp,
  arrowDown,
  plus,
  minus,
  search,
  calendar,
  clock,
  menu,
  moreHorizontal,
  moreVertical,
  circle,
  dot,
  home,
  settings,
  bell,
  mail,
  heart,
  star,
  eye,
  eyeOff,
  copy,
  pencil,
  logOut,
  inbox,
  file,
  folder,
  image,
  link,
  globe,
  lock,
  bold,
  italic,
  underline,
  alignLeft,
  alignCenter,
  alignRight,
  panelLeft,
  gripVertical,
  gripHorizontal,
  upload,
  download,
  refresh,
  filter,
  creditCard,
  command,
  keyboard,
  smile,
  share,
  loader,
  layers,
  chart,
}

/// Draws one of [RubberIcons]. Color and size come from [IconTheme] unless given.
class RubberIcon extends StatelessWidget {
  const RubberIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
  });

  final RubberIcons icon;
  final double? size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final s = size ?? iconTheme.size ?? 20;
    final c =
        color ??
        iconTheme.color ??
        DefaultTextStyle.of(context).style.color ??
        const Color(0xFF000000);
    final paint = CustomPaint(
      size: Size.square(s),
      painter: _RubberIconPainter(icon, c, strokeWidth),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: paint);
    return Semantics(label: semanticLabel, child: paint);
  }
}

class _RubberIconPainter extends CustomPainter {
  _RubberIconPainter(this.icon, this.color, this.strokeWidth);

  final RubberIcons icon;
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

    void dot(double x, double y) =>
        canvas.drawCircle(Offset(x, y), strokeWidth * 0.62, fill);

    switch (icon) {
      case RubberIcons.chevronDown:
        line(const [Offset(6, 9), Offset(12, 15), Offset(18, 9)]);
      case RubberIcons.chevronRight:
        line(const [Offset(9, 6), Offset(15, 12), Offset(9, 18)]);
      case RubberIcons.info:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        line(const [Offset(12, 16), Offset(12, 11.5)]);
        dot(12, 8);
      case RubberIcons.circleCheck:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        line(const [Offset(8.5, 12.2), Offset(11, 14.7), Offset(15.8, 9.6)]);
      case RubberIcons.triangleAlert:
        final p = Path()
          ..moveTo(10.29, 3.86)
          ..lineTo(1.82, 18)
          ..arcToPoint(
            const Offset(3.53, 21),
            radius: const Radius.circular(2),
            clockwise: false,
          )
          ..lineTo(20.47, 21)
          ..arcToPoint(
            const Offset(22.18, 18),
            radius: const Radius.circular(2),
            clockwise: false,
          )
          ..lineTo(13.71, 3.86)
          ..arcToPoint(
            const Offset(10.29, 3.86),
            radius: const Radius.circular(2),
            clockwise: false,
          )
          ..close();
        canvas.drawPath(p, stroke);
        line(const [Offset(12, 9), Offset(12, 13)]);
        dot(12, 17);
      case RubberIcons.circleAlert:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        line(const [Offset(12, 7.5), Offset(12, 12.5)]);
        dot(12, 16.2);
      case RubberIcons.terminal:
        line(const [Offset(4, 17), Offset(10, 11), Offset(4, 5)]);
        line(const [Offset(12, 19), Offset(20, 19)]);
      case RubberIcons.close:
        line(const [Offset(18, 6), Offset(6, 18)]);
        line(const [Offset(6, 6), Offset(18, 18)]);
      case RubberIcons.check:
        line(const [Offset(20, 6), Offset(9, 17), Offset(4, 12)]);
      case RubberIcons.user:
        canvas.drawCircle(const Offset(12, 7.5), 4, stroke);
        final p = Path()
          ..moveTo(4.5, 21)
          ..lineTo(4.5, 19.5)
          ..cubicTo(4.5, 16.5, 7, 14.5, 9.5, 14.5)
          ..lineTo(14.5, 14.5)
          ..cubicTo(17, 14.5, 19.5, 16.5, 19.5, 19.5)
          ..lineTo(19.5, 21);
        canvas.drawPath(p, stroke);
      case RubberIcons.sparkles:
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
      case RubberIcons.sun:
        canvas.drawCircle(const Offset(12, 12), 4, stroke);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final d = Offset(math.cos(a), math.sin(a));
          line([
            const Offset(12, 12) + d * 7.5,
            const Offset(12, 12) + d * 9.5,
          ]);
        }
      case RubberIcons.moon:
        final p = Path()
          ..moveTo(12, 3)
          ..arcToPoint(
            const Offset(21, 12),
            radius: const Radius.circular(6.5),
            clockwise: false,
          )
          ..arcToPoint(
            const Offset(12, 3),
            radius: const Radius.circular(9),
            largeArc: true,
            clockwise: true,
          )
          ..close();
        canvas.drawPath(p, stroke);
      case RubberIcons.trash:
        line(const [Offset(3, 6), Offset(21, 6)]);
        final p = Path()
          ..moveTo(19, 6)
          ..lineTo(18, 20)
          ..arcToPoint(const Offset(16, 22), radius: const Radius.circular(2))
          ..lineTo(8, 22)
          ..arcToPoint(const Offset(6, 20), radius: const Radius.circular(2))
          ..lineTo(5, 6);
        canvas.drawPath(p, stroke);
        line(const [
          Offset(8, 6),
          Offset(8, 4),
          Offset(10, 2),
          Offset(14, 2),
          Offset(16, 4),
          Offset(16, 6),
        ]);
      case RubberIcons.chevronUp:
        line(const [Offset(6, 15), Offset(12, 9), Offset(18, 15)]);
      case RubberIcons.chevronLeft:
        line(const [Offset(15, 6), Offset(9, 12), Offset(15, 18)]);
      case RubberIcons.chevronsUpDown:
        line(const [Offset(7, 9), Offset(12, 4), Offset(17, 9)]);
        line(const [Offset(7, 15), Offset(12, 20), Offset(17, 15)]);
      case RubberIcons.chevronsLeft:
        line(const [Offset(11, 7), Offset(6, 12), Offset(11, 17)]);
        line(const [Offset(18, 7), Offset(13, 12), Offset(18, 17)]);
      case RubberIcons.chevronsRight:
        line(const [Offset(13, 7), Offset(18, 12), Offset(13, 17)]);
        line(const [Offset(6, 7), Offset(11, 12), Offset(6, 17)]);
      case RubberIcons.arrowLeft:
        line(const [Offset(19, 12), Offset(5, 12)]);
        line(const [Offset(12, 19), Offset(5, 12), Offset(12, 5)]);
      case RubberIcons.arrowRight:
        line(const [Offset(5, 12), Offset(19, 12)]);
        line(const [Offset(12, 5), Offset(19, 12), Offset(12, 19)]);
      case RubberIcons.arrowUp:
        line(const [Offset(12, 19), Offset(12, 5)]);
        line(const [Offset(5, 12), Offset(12, 5), Offset(19, 12)]);
      case RubberIcons.arrowDown:
        line(const [Offset(12, 5), Offset(12, 19)]);
        line(const [Offset(19, 12), Offset(12, 19), Offset(5, 12)]);
      case RubberIcons.plus:
        line(const [Offset(12, 5), Offset(12, 19)]);
        line(const [Offset(5, 12), Offset(19, 12)]);
      case RubberIcons.minus:
        line(const [Offset(5, 12), Offset(19, 12)]);
      case RubberIcons.search:
        canvas.drawCircle(const Offset(11, 11), 7, stroke);
        line(const [Offset(21, 21), Offset(16.2, 16.2)]);
      case RubberIcons.calendar:
        canvas.drawRRect(
          RRect.fromLTRBR(3, 4, 21, 22, const Radius.circular(2.5)),
          stroke,
        );
        line(const [Offset(16, 2), Offset(16, 6)]);
        line(const [Offset(8, 2), Offset(8, 6)]);
        line(const [Offset(3, 10), Offset(21, 10)]);
      case RubberIcons.clock:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        line(const [Offset(12, 6), Offset(12, 12), Offset(16, 14)]);
      case RubberIcons.menu:
        line(const [Offset(4, 6), Offset(20, 6)]);
        line(const [Offset(4, 12), Offset(20, 12)]);
        line(const [Offset(4, 18), Offset(20, 18)]);
      case RubberIcons.moreHorizontal:
        dot(5, 12);
        dot(12, 12);
        dot(19, 12);
      case RubberIcons.moreVertical:
        dot(12, 5);
        dot(12, 12);
        dot(12, 19);
      case RubberIcons.circle:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
      case RubberIcons.dot:
        canvas.drawCircle(const Offset(12, 12), 4.5, fill);
      case RubberIcons.home:
        final p = Path()
          ..moveTo(3, 10)
          ..lineTo(12, 3)
          ..lineTo(21, 10)
          ..lineTo(21, 20)
          ..arcToPoint(const Offset(19, 22), radius: const Radius.circular(2))
          ..lineTo(5, 22)
          ..arcToPoint(const Offset(3, 20), radius: const Radius.circular(2))
          ..close();
        canvas.drawPath(p, stroke);
        line(const [
          Offset(9, 22),
          Offset(9, 14),
          Offset(15, 14),
          Offset(15, 22),
        ]);
      case RubberIcons.settings:
        canvas.drawCircle(const Offset(12, 12), 3, stroke);
        final gear = Path();
        for (var i = 0; i < 16; i++) {
          final a = i * math.pi / 8 - math.pi / 16;
          final r = i.isEven ? 9.6 : 7.4;
          final pt = Offset(12 + math.cos(a) * r, 12 + math.sin(a) * r);
          if (i == 0) {
            gear.moveTo(pt.dx, pt.dy);
          } else {
            gear.lineTo(pt.dx, pt.dy);
          }
          final a2 = a + math.pi / 8;
          gear.lineTo(12 + math.cos(a2) * r, 12 + math.sin(a2) * r);
        }
        gear.close();
        canvas.drawPath(gear, stroke);
      case RubberIcons.bell:
        final p = Path()
          ..moveTo(6, 16)
          ..lineTo(6, 10)
          ..arcToPoint(const Offset(18, 10), radius: const Radius.circular(6))
          ..lineTo(18, 16)
          ..lineTo(20, 18)
          ..lineTo(4, 18)
          ..close();
        canvas.drawPath(p, stroke);
        line(const [Offset(10.3, 21), Offset(13.7, 21)]);
      case RubberIcons.mail:
        canvas.drawRRect(
          RRect.fromLTRBR(2, 4, 22, 20, const Radius.circular(2.5)),
          stroke,
        );
        line(const [Offset(2.5, 6.5), Offset(12, 13), Offset(21.5, 6.5)]);
      case RubberIcons.heart:
        final p = Path()
          ..moveTo(12, 20.5)
          ..cubicTo(4, 15, 1.5, 11, 3, 7)
          ..cubicTo(4.5, 3.5, 9.5, 3, 12, 7)
          ..cubicTo(14.5, 3, 19.5, 3.5, 21, 7)
          ..cubicTo(22.5, 11, 20, 15, 12, 20.5)
          ..close();
        canvas.drawPath(p, stroke);
      case RubberIcons.star:
        final p = Path();
        for (var i = 0; i < 10; i++) {
          final a = -math.pi / 2 + i * math.pi / 5;
          final r = i.isEven ? 10.0 : 4.4;
          final pt = Offset(12 + math.cos(a) * r, 12.8 + math.sin(a) * r);
          if (i == 0) {
            p.moveTo(pt.dx, pt.dy);
          } else {
            p.lineTo(pt.dx, pt.dy);
          }
        }
        p.close();
        canvas.drawPath(p, stroke);
      case RubberIcons.eye:
        final p = Path()
          ..moveTo(2, 12)
          ..quadraticBezierTo(12, 1, 22, 12)
          ..quadraticBezierTo(12, 23, 2, 12)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawCircle(const Offset(12, 12), 3, stroke);
      case RubberIcons.eyeOff:
        final p = Path()
          ..moveTo(2, 12)
          ..quadraticBezierTo(12, 1, 22, 12)
          ..quadraticBezierTo(12, 23, 2, 12)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawCircle(const Offset(12, 12), 3, stroke);
        line(const [Offset(3, 3), Offset(21, 21)]);
      case RubberIcons.copy:
        canvas.drawRRect(
          RRect.fromLTRBR(9, 9, 21, 21, const Radius.circular(2)),
          stroke,
        );
        line(const [
          Offset(5, 15),
          Offset(4, 15),
          Offset(3, 14),
          Offset(3, 4),
          Offset(4, 3),
          Offset(14, 3),
          Offset(15, 4),
          Offset(15, 5),
        ]);
      case RubberIcons.pencil:
        final p = Path()
          ..moveTo(16.5, 3.5)
          ..lineTo(20.5, 7.5)
          ..lineTo(8, 20)
          ..lineTo(3, 21)
          ..lineTo(4, 16)
          ..close();
        canvas.drawPath(p, stroke);
        line(const [Offset(14, 6), Offset(18, 10)]);
      case RubberIcons.logOut:
        line(const [
          Offset(9, 21),
          Offset(5, 21),
          Offset(3, 19),
          Offset(3, 5),
          Offset(5, 3),
          Offset(9, 3),
        ]);
        line(const [Offset(16, 17), Offset(21, 12), Offset(16, 7)]);
        line(const [Offset(21, 12), Offset(9, 12)]);
      case RubberIcons.inbox:
        line(const [
          Offset(22, 12),
          Offset(16, 12),
          Offset(14, 15),
          Offset(10, 15),
          Offset(8, 12),
          Offset(2, 12),
        ]);
        final p = Path()
          ..moveTo(5.5, 5)
          ..lineTo(18.5, 5)
          ..lineTo(22, 12)
          ..lineTo(22, 18)
          ..arcToPoint(const Offset(20, 20), radius: const Radius.circular(2))
          ..lineTo(4, 20)
          ..arcToPoint(const Offset(2, 18), radius: const Radius.circular(2))
          ..lineTo(2, 12)
          ..close();
        canvas.drawPath(p, stroke);
      case RubberIcons.file:
        line(const [
          Offset(14, 2),
          Offset(6, 2),
          Offset(4, 4),
          Offset(4, 20),
          Offset(6, 22),
          Offset(18, 22),
          Offset(20, 20),
          Offset(20, 8),
          Offset(14, 2),
        ]);
        line(const [Offset(14, 2), Offset(14, 8), Offset(20, 8)]);
      case RubberIcons.folder:
        line(const [
          Offset(4, 20),
          Offset(20, 20),
          Offset(22, 18),
          Offset(22, 8),
          Offset(20, 6),
          Offset(12, 6), //
          Offset(10, 3),
          Offset(4, 3),
          Offset(2, 5),
          Offset(2, 18),
          Offset(4, 20),
        ]);
      case RubberIcons.image:
        canvas.drawRRect(
          RRect.fromLTRBR(3, 3, 21, 21, const Radius.circular(2.5)),
          stroke,
        );
        canvas.drawCircle(const Offset(9, 9), 2, stroke);
        line(const [Offset(21, 15), Offset(16, 10), Offset(5, 21)]);
      case RubberIcons.link:
        final a = Path()
          ..moveTo(10, 13)
          ..cubicTo(11.5, 15, 14.5, 15.2, 16.2, 13.5)
          ..lineTo(19.2, 10.5)
          ..cubicTo(21, 8.6, 20.8, 5.6, 18.6, 4)
          ..cubicTo(16.8, 2.8, 14.6, 3.2, 13.2, 4.6)
          ..lineTo(11.5, 6.3);
        final b = Path()
          ..moveTo(14, 11)
          ..cubicTo(12.5, 9, 9.5, 8.8, 7.8, 10.5)
          ..lineTo(4.8, 13.5)
          ..cubicTo(3, 15.4, 3.2, 18.4, 5.4, 20)
          ..cubicTo(7.2, 21.2, 9.4, 20.8, 10.8, 19.4)
          ..lineTo(12.5, 17.7);
        canvas.drawPath(a, stroke);
        canvas.drawPath(b, stroke);
      case RubberIcons.globe:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        line(const [Offset(2, 12), Offset(22, 12)]);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(12, 12), width: 9, height: 20),
          stroke,
        );
      case RubberIcons.lock:
        canvas.drawRRect(
          RRect.fromLTRBR(4, 11, 20, 22, const Radius.circular(2.5)),
          stroke,
        );
        final p = Path()
          ..moveTo(7.5, 11)
          ..lineTo(7.5, 7)
          ..arcToPoint(
            const Offset(16.5, 7),
            radius: const Radius.circular(4.5),
          )
          ..lineTo(16.5, 11);
        canvas.drawPath(p, stroke);
      case RubberIcons.bold:
        final p = Path()
          ..moveTo(6, 4)
          ..lineTo(13.5, 4)
          ..arcToPoint(const Offset(13.5, 12), radius: const Radius.circular(4))
          ..lineTo(6, 12)
          ..close()
          ..moveTo(6, 12)
          ..lineTo(14.5, 12)
          ..arcToPoint(const Offset(14.5, 20), radius: const Radius.circular(4))
          ..lineTo(6, 20)
          ..close();
        canvas.drawPath(p, stroke..strokeWidth = strokeWidth * 1.25);
      case RubberIcons.italic:
        line(const [Offset(19, 4), Offset(10, 4)]);
        line(const [Offset(14, 20), Offset(5, 20)]);
        line(const [Offset(15, 4), Offset(9, 20)]);
      case RubberIcons.underline:
        final p = Path()
          ..moveTo(6, 3)
          ..lineTo(6, 10)
          ..arcToPoint(
            const Offset(18, 10),
            radius: const Radius.circular(6),
            clockwise: false,
          )
          ..lineTo(18, 3);
        canvas.drawPath(p, stroke);
        line(const [Offset(4, 21), Offset(20, 21)]);
      case RubberIcons.alignLeft:
        line(const [Offset(3, 6), Offset(21, 6)]);
        line(const [Offset(3, 12), Offset(15, 12)]);
        line(const [Offset(3, 18), Offset(18, 18)]);
      case RubberIcons.alignCenter:
        line(const [Offset(3, 6), Offset(21, 6)]);
        line(const [Offset(7, 12), Offset(17, 12)]);
        line(const [Offset(5, 18), Offset(19, 18)]);
      case RubberIcons.alignRight:
        line(const [Offset(3, 6), Offset(21, 6)]);
        line(const [Offset(9, 12), Offset(21, 12)]);
        line(const [Offset(6, 18), Offset(21, 18)]);
      case RubberIcons.panelLeft:
        canvas.drawRRect(
          RRect.fromLTRBR(3, 3, 21, 21, const Radius.circular(2.5)),
          stroke,
        );
        line(const [Offset(9, 3), Offset(9, 21)]);
      case RubberIcons.gripVertical:
        for (final y in const [5.0, 12.0, 19.0]) {
          dot(9, y);
          dot(15, y);
        }
      case RubberIcons.gripHorizontal:
        for (final x in const [5.0, 12.0, 19.0]) {
          dot(x, 9);
          dot(x, 15);
        }
      case RubberIcons.upload:
        line(const [
          Offset(21, 15),
          Offset(21, 19),
          Offset(19, 21),
          Offset(5, 21),
          Offset(3, 19),
          Offset(3, 15),
        ]);
        line(const [Offset(17, 8), Offset(12, 3), Offset(7, 8)]);
        line(const [Offset(12, 3), Offset(12, 15)]);
      case RubberIcons.download:
        line(const [
          Offset(21, 15),
          Offset(21, 19),
          Offset(19, 21),
          Offset(5, 21),
          Offset(3, 19),
          Offset(3, 15),
        ]);
        line(const [Offset(7, 10), Offset(12, 15), Offset(17, 10)]);
        line(const [Offset(12, 15), Offset(12, 3)]);
      case RubberIcons.refresh:
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 12), radius: 8.5),
          -math.pi * 0.35,
          math.pi * 1.75,
          false,
          stroke,
        );
        line(const [Offset(21, 3), Offset(20.5, 8.5), Offset(15, 8)]);
      case RubberIcons.filter:
        final p = Path()
          ..moveTo(3, 4)
          ..lineTo(21, 4)
          ..lineTo(14, 12.5)
          ..lineTo(14, 20)
          ..lineTo(10, 18)
          ..lineTo(10, 12.5)
          ..close();
        canvas.drawPath(p, stroke);
      case RubberIcons.creditCard:
        canvas.drawRRect(
          RRect.fromLTRBR(2, 5, 22, 19, const Radius.circular(2.5)),
          stroke,
        );
        line(const [Offset(2, 10), Offset(22, 10)]);
        line(const [Offset(6, 15), Offset(9, 15)]);
      case RubberIcons.command:
        final p = Path()
          ..moveTo(9, 9)
          ..lineTo(9, 6)
          ..arcToPoint(
            const Offset(6, 9),
            radius: const Radius.circular(3),
            largeArc: true,
            clockwise: false,
          )
          ..lineTo(18, 9)
          ..arcToPoint(
            const Offset(15, 6),
            radius: const Radius.circular(3),
            largeArc: true,
            clockwise: false,
          )
          ..lineTo(15, 18)
          ..arcToPoint(
            const Offset(18, 15),
            radius: const Radius.circular(3),
            largeArc: true,
            clockwise: false,
          )
          ..lineTo(6, 15)
          ..arcToPoint(
            const Offset(9, 18),
            radius: const Radius.circular(3),
            largeArc: true,
            clockwise: false,
          )
          ..close();
        canvas.drawPath(p, stroke);
      case RubberIcons.keyboard:
        canvas.drawRRect(
          RRect.fromLTRBR(2, 5, 22, 19, const Radius.circular(2.5)),
          stroke,
        );
        for (final x in const [6.0, 10.0, 14.0, 18.0]) {
          dot(x, 9.5);
        }
        line(const [Offset(7, 14.5), Offset(17, 14.5)]);
      case RubberIcons.smile:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        final p = Path()
          ..moveTo(8, 14)
          ..quadraticBezierTo(12, 18.5, 16, 14);
        canvas.drawPath(p, stroke);
        dot(9, 9.5);
        dot(15, 9.5);
      case RubberIcons.share:
        canvas.drawCircle(const Offset(18, 5), 3, stroke);
        canvas.drawCircle(const Offset(6, 12), 3, stroke);
        canvas.drawCircle(const Offset(18, 19), 3, stroke);
        line(const [Offset(8.6, 13.5), Offset(15.4, 17.5)]);
        line(const [Offset(15.4, 6.5), Offset(8.6, 10.5)]);
      case RubberIcons.loader:
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final d = Offset(math.cos(a), math.sin(a));
          canvas.drawLine(
            const Offset(12, 12) + d * 5,
            const Offset(12, 12) + d * 9.5,
            Paint()
              ..color = color.withValues(alpha: color.a * (0.25 + 0.75 * i / 7))
              ..strokeWidth = strokeWidth
              ..strokeCap = StrokeCap.round,
          );
        }
      case RubberIcons.layers:
        final p = Path()
          ..moveTo(12, 2.5)
          ..lineTo(22, 7.5)
          ..lineTo(12, 12.5)
          ..lineTo(2, 7.5)
          ..close();
        canvas.drawPath(p, stroke);
        line(const [Offset(2, 12), Offset(12, 17), Offset(22, 12)]);
        line(const [Offset(2, 16.5), Offset(12, 21.5), Offset(22, 16.5)]);
      case RubberIcons.chart:
        line(const [Offset(3, 3), Offset(3, 21), Offset(21, 21)]);
        line(const [Offset(8, 17), Offset(8, 12)]);
        line(const [Offset(13, 17), Offset(13, 7)]);
        line(const [Offset(18, 17), Offset(18, 10)]);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RubberIconPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}
