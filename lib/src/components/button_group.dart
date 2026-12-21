import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_theme.dart';

/// Buttons fused into one rubber bar.
///
/// The group is a single rubber body; its children sit inside it as
/// segments separated by pressed-in grooves. Use ghost buttons for the
/// segments (`RubberButton(variant: RubberButtonVariant.ghost, ...)`): each
/// lights up on hover and squashes on press, and the whole bar dimples where
/// you press it. A [RubberButtonGroupText] makes a label segment and a
/// `RubberInput` (wrap it in `Expanded` to let it grow) an input segment.
///
/// Nest groups to make separate bars with a gap between them:
///
/// ```dart
/// RubberButtonGroup(children: [
///   RubberButtonGroup(children: [back, forward]),
///   RubberButtonGroup(children: [archive, report, snooze]),
/// ])
/// ```
class RubberButtonGroup extends StatelessWidget {
  const RubberButtonGroup({
    super.key,
    required this.children,
    this.orientation = Axis.horizontal,
    this.separators = true,
    this.spacing = 8,
    this.padding = 3,
    this.color,
    this.borderRadius,
    this.semanticLabel,
  });

  /// Segments: buttons, [RubberButtonGroupText], inputs, popover triggers,
  /// [RubberButtonGroupSeparator]s, or nested [RubberButtonGroup]s.
  final List<Widget> children;

  /// [Axis.vertical] stacks the segments (they share the widest width).
  final Axis orientation;

  /// Put a groove between every two segments automatically. Turn it off to
  /// place [RubberButtonGroupSeparator]s yourself.
  final bool separators;

  /// Gap between nested groups.
  final double spacing;

  /// Rubber between the bar's rim and its segments.
  final double padding;

  /// Rubber of the bar. Defaults to the theme's surface.
  final RubberColor? color;

  /// Corner radius of the segments; the bar adds [padding] to it.
  final double? borderRadius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final pieces = <Widget>[];
    var run = <Widget>[];
    void flush() {
      if (run.isEmpty) return;
      pieces.add(
        _GroupBar(
          orientation: orientation,
          separators: separators,
          padding: padding,
          color: color,
          borderRadius: borderRadius,
          children: run,
        ),
      );
      run = <Widget>[];
    }

    for (final child in children) {
      if (child is RubberButtonGroup) {
        flush();
        pieces.add(child);
      } else {
        run.add(child);
      }
    }
    flush();

    Widget result;
    if (pieces.length == 1) {
      result = pieces.single;
    } else {
      result = Flex(
        direction: orientation,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < pieces.length; i++) ...[
            if (i > 0)
              SizedBox(
                width: orientation == Axis.horizontal ? spacing : 0,
                height: orientation == Axis.vertical ? spacing : 0,
              ),
            pieces[i],
          ],
        ],
      );
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: result,
    );
  }
}

class _ButtonGroupScope extends InheritedWidget {
  const _ButtonGroupScope({required this.orientation, required super.child});

  final Axis orientation;

  @override
  bool updateShouldNotify(_ButtonGroupScope oldWidget) =>
      oldWidget.orientation != orientation;
}

/// One fused rubber bar.
class _GroupBar extends StatefulWidget {
  const _GroupBar({
    required this.children,
    required this.orientation,
    required this.separators,
    required this.padding,
    this.color,
    this.borderRadius,
  });

  final List<Widget> children;
  final Axis orientation;
  final bool separators;
  final double padding;
  final RubberColor? color;
  final double? borderRadius;

  @override
  State<_GroupBar> createState() => _GroupBarState();
}

class _GroupBarState extends State<_GroupBar> {
  final RubberController _bar = RubberController();
  final GlobalKey _barKey = GlobalKey();

  /// The bar dimples where a segment is pressed.
  void _poke(PointerDownEvent e) {
    final box = _barKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    _bar.poke(box.globalToLocal(e.position), 0.35);
  }

  Widget _segment(Widget child) {
    if (child is Flexible) {
      return Flexible(
        flex: child.flex,
        fit: child.fit,
        child: Listener(onPointerDown: _poke, child: child.child),
      );
    }
    return Listener(onPointerDown: _poke, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final horizontal = widget.orientation == Axis.horizontal;
    final kids = widget.children;
    final segments = <Widget>[];
    for (var i = 0; i < kids.length; i++) {
      final child = kids[i];
      final isSeparator = child is RubberButtonGroupSeparator;
      if (i > 0 &&
          widget.separators &&
          !isSeparator &&
          kids[i - 1] is! RubberButtonGroupSeparator) {
        segments.add(
          _Groove(axis: horizontal ? Axis.vertical : Axis.horizontal),
        );
      }
      segments.add(isSeparator ? child : _segment(child));
    }

    final Widget content = horizontal
        ? IntrinsicHeight(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: segments,
            ),
          )
        : IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: segments,
            ),
          );

    return _ButtonGroupScope(
      orientation: widget.orientation,
      child: RubberBody(
        key: _barKey,
        controller: _bar,
        color: widget.color ?? theme.surface,
        padding: EdgeInsets.all(widget.padding),
        borderRadius: (widget.borderRadius ?? theme.radius) + widget.padding,
        squishiness: 0.4,
        child: content,
      ),
    );
  }
}

/// A groove between two segments of a [RubberButtonGroup].
///
/// Grooves are added automatically; place this yourself when the group's
/// `separators` is off.
class RubberButtonGroupSeparator extends StatelessWidget {
  const RubberButtonGroupSeparator({super.key});

  @override
  Widget build(BuildContext context) {
    final orientation =
        context
            .dependOnInheritedWidgetOfExactType<_ButtonGroupScope>()
            ?.orientation ??
        Axis.horizontal;
    return _Groove(
      axis: orientation == Axis.horizontal ? Axis.vertical : Axis.horizontal,
    );
  }
}

/// A non-interactive label segment of a [RubberButtonGroup] (e.g. a unit or
/// a URL scheme next to an input).
class RubberButtonGroupText extends StatelessWidget {
  const RubberButtonGroupText({super.key, required this.child, this.leading});

  final Widget child;

  /// Optional icon before the text.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final ink = theme.mutedForeground;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                IconTheme.merge(
                  data: IconThemeData(size: 16, color: ink),
                  child: leading!,
                ),
                const SizedBox(width: 7),
              ],
              DefaultTextStyle.merge(
                style: theme.textStyle.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                  color: ink,
                ),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A short pressed-in groove (cheap: no animation, intrinsic-size safe).
class _Groove extends StatelessWidget {
  const _Groove({required this.axis});

  /// Direction the groove runs in.
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final vertical = axis == Axis.vertical;
    return CustomPaint(
      painter: _GroovePainter(
        vertical: vertical,
        shade: theme.glow
            ? const Color(0xB3000000)
            : theme.surface.deep.withValues(alpha: 0.3),
        light: theme.glow
            ? theme.surface.rim.withValues(alpha: 0.16)
            : const Color(0xE6FFFFFF),
      ),
      child: SizedBox(width: vertical ? 9 : 0, height: vertical ? 0 : 9),
    );
  }
}

class _GroovePainter extends CustomPainter {
  _GroovePainter({
    required this.vertical,
    required this.shade,
    required this.light,
  });

  final bool vertical;
  final Color shade;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 8.0;
    final length = vertical ? size.height : size.width;
    if (length <= inset * 2) return;
    final mid = vertical ? size.width / 2 : size.height / 2;
    Offset at(double along, double across) =>
        vertical ? Offset(mid + across, along) : Offset(along, mid + across);
    final shadePaint = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = shade;
    final lightPaint = Paint()
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = light;
    canvas.drawLine(at(inset, -0.4), at(length - inset, -0.4), shadePaint);
    canvas.drawLine(at(inset, 1.2), at(length - inset, 1.2), lightPaint);
  }

  @override
  bool shouldRepaint(_GroovePainter old) =>
      old.vertical != vertical || old.shade != shade || old.light != light;
}
