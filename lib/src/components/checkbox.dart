import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// A checkbox: an empty rubber well that a glossy rubber cap pops into when
/// checked, with the check mark drawn in as it lands.
///
/// [value] null shows the indeterminate state (a dash); set [tristate] to
/// let taps cycle through it.
class RubberCheckbox extends StatefulWidget {
  const RubberCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.tristate = false,
    this.label,
    this.description,
    this.size = 22,
    this.color,
    this.invalid = false,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  });

  final bool? value;

  /// Null disables the checkbox.
  final ValueChanged<bool?>? onChanged;
  final bool tristate;

  /// Text next to the box; tapping it toggles too.
  final Widget? label;

  /// Muted helper text under the label.
  final Widget? description;
  final double size;

  /// Rubber of the checked cap. Defaults to the theme's primary.
  final RubberColor? color;
  final bool invalid;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  @override
  State<RubberCheckbox> createState() => _RubberCheckboxState();
}

class _RubberCheckboxState extends State<RubberCheckbox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 170),
    value: widget.value != false ? 1 : 0,
  );
  final RubberController _well = RubberController();
  final RubberController _cap = RubberController();
  bool _focused = false;
  bool _hovered = false;
  bool? _shown;

  bool get _enabled => widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _shown = widget.value;
  }

  @override
  void didUpdateWidget(RubberCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      if (widget.value == false) {
        _pop.reverse();
      } else {
        if (oldWidget.value == false) _pop.forward(from: 0);
        _shown = widget.value;
        _cap.jiggle(0.5);
      }
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!_enabled) return;
    final next = switch (widget.value) {
      false => true,
      true => widget.tristate ? null : false,
      null => false,
    };
    _well.jiggle(0.6);
    widget.onChanged!(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.color ?? theme.primary;
    final s = widget.size;
    final radius = s * 0.3;

    final box = SizedBox.square(
      dimension: s,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: RubberBody(
              controller: _well,
              inset: true,
              interactive: false,
              texture: RubberTexture.none,
              borderRadius: radius,
              elevation: 0,
              focused: _focused,
              ringColor: widget.invalid
                  ? theme.destructive.colors.first
                  : (_hovered ? theme.focusRing.withValues(alpha: 0.35) : null),
              ringWidth: widget.invalid ? 1.5 : 1,
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _pop,
              builder: (context, _) {
                final v = _pop.value;
                if (v <= 0.001) return const SizedBox.shrink();
                final reversing = _pop.status == AnimationStatus.reverse;
                // Drops in with an elastic overshoot; shrinks away when unchecked.
                final scale = reversing
                    ? 0.4 + 0.6 * v
                    : 1 - math.exp(-6 * v) * math.cos(11 * v) * (1 - v) * 0.85;
                return RubberFade(
                  opacity: reversing ? v : (v * 4).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: scale,
                    child: RubberBody(
                      controller: _cap,
                      color: color,
                      interactive: false,
                      borderRadius: radius,
                      elevation: 0.7,
                      child: CustomPaint(
                        size: Size.square(s),
                        painter: _MarkPainter(
                          indeterminate: _shown == null,
                          progress: reversing
                              ? 1
                              : ((v - 0.25) / 0.5).clamp(0.0, 1.0),
                          color: color.on,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );

    Widget result = box;
    if (widget.label != null || widget.description != null) {
      result = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          box,
          const SizedBox(width: 10),
          Flexible(
            child: Padding(
              padding: EdgeInsets.only(top: math.max(0, (s - 19) / 2)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.label != null)
                    DefaultTextStyle.merge(
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                      child: widget.label!,
                    ),
                  if (widget.description != null) ...[
                    const SizedBox(height: 3),
                    DefaultTextStyle.merge(
                      style: theme.typography.small.copyWith(
                        color: theme.mutedForeground,
                        fontWeight: FontWeight.w400,
                      ),
                      child: widget.description!,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Semantics(
      checked: widget.value == true,
      mixed: widget.tristate && widget.value == null,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? _toggle : null,
          child: RubberFade(opacity: _enabled ? 1 : 0.5, child: result),
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({
    required this.indeterminate,
    required this.progress,
    required this.color,
  });

  final bool indeterminate;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final w = size.width;
    final path = indeterminate
        ? (Path()
            ..moveTo(w * 0.28, w * 0.5)
            ..lineTo(w * 0.72, w * 0.5))
        : (Path()
            ..moveTo(w * 0.26, w * 0.52)
            ..lineTo(w * 0.43, w * 0.69)
            ..lineTo(w * 0.75, w * 0.34));
    final metric = path.computeMetrics().toList();
    final total = metric.fold<double>(0, (a, m) => a + m.length);
    var remaining = total * progress;
    final drawn = Path();
    for (final m in metric) {
      final len = math.min(remaining, m.length);
      drawn.addPath(m.extractPath(0, len), Offset.zero);
      remaining -= len;
      if (remaining <= 0) break;
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, w * 0.12)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      drawn.shift(const Offset(0, 0.8)),
      stroke..color = const Color(0x33000000),
    );
    canvas.drawPath(drawn, stroke..color = color);
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, w * 0.04)
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w, w), [
          const Color(0x55FFFFFF),
          const Color(0x00FFFFFF),
        ]),
    );
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.indeterminate != indeterminate ||
      old.progress != progress ||
      old.color != color;
}
