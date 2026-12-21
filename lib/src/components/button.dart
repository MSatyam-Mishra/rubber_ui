import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'spinner.dart';

/// Visual style of a [RubberButton].
enum RubberButtonVariant {
  /// Holographic primary rubber.
  primary,

  /// Quiet lilac (light) / dusk (dark) rubber without texture.
  secondary,

  /// See-through rubber that fills in on hover.
  outline,

  /// No surface until hovered.
  ghost,

  /// Cherry rubber for dangerous actions.
  destructive,

  /// Text with a rubber-band underline that twangs on hover.
  link,
}

/// Size of a [RubberButton].
enum RubberButtonSize { sm, md, lg, icon }

/// A rubber button: squashes when pressed, stretches when dragged past its
/// edge, wobbles back. Activates with tap, Enter or Space.
class RubberButton extends StatefulWidget {
  const RubberButton({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.variant = RubberButtonVariant.primary,
    this.size = RubberButtonSize.md,
    this.leading,
    this.trailing,
    this.loading = false,
    this.color,
    this.pill = false,
    this.texture,
    this.finish,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.tooltip,
    this.expand = false,
  });

  /// Shorthand for an icon-only button (`size: RubberButtonSize.icon`).
  const RubberButton.icon({
    super.key,
    required Widget icon,
    this.onPressed,
    this.onLongPress,
    this.variant = RubberButtonVariant.secondary,
    this.loading = false,
    this.color,
    this.pill = false,
    this.texture,
    this.finish,
    this.focusNode,
    this.autofocus = false,
    required String this.semanticLabel,
    this.tooltip,
  }) : child = icon,
       size = RubberButtonSize.icon,
       leading = null,
       trailing = null,
       expand = false;

  final Widget child;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final RubberButtonVariant variant;
  final RubberButtonSize size;

  /// Icon (or any widget) before / after the label.
  final Widget? leading;
  final Widget? trailing;

  /// Replaces [leading] with a spinner and disables the button.
  final bool loading;

  /// Overrides the variant's rubber.
  final RubberColor? color;

  /// Fully rounded ends.
  final bool pill;
  final RubberTexture? texture;
  final RubberFinish? finish;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  /// Accessibility hint; also used as the semantic label of icon buttons.
  final String? tooltip;

  /// Stretch to the available width.
  final bool expand;

  @override
  State<RubberButton> createState() => _RubberButtonState();
}

class _RubberButtonState extends State<RubberButton> {
  final RubberController _body = RubberController();
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled =>
      (widget.onPressed != null || widget.onLongPress != null) &&
      !widget.loading;

  void _activate() {
    if (widget.onPressed == null || widget.loading) return;
    _body.jiggle(0.9);
    _twang?.call();
    widget.onPressed!();
  }

  VoidCallback? _twang;

  ({EdgeInsets padding, double font, double icon, double gap, double minHeight})
  get _metrics {
    switch (widget.size) {
      case RubberButtonSize.sm:
        return (
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          font: 13,
          icon: 15,
          gap: 6,
          minHeight: 32,
        );
      case RubberButtonSize.md:
        return (
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          font: 14,
          icon: 16,
          gap: 8,
          minHeight: 40,
        );
      case RubberButtonSize.lg:
        return (
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13),
          font: 15.5,
          icon: 18,
          gap: 10,
          minHeight: 48,
        );
      case RubberButtonSize.icon:
        return (
          padding: const EdgeInsets.all(10),
          font: 14,
          icon: 18,
          gap: 0,
          minHeight: 40,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final m = _metrics;
    final variant = widget.variant;

    final RubberColor color =
        widget.color ??
        switch (variant) {
          RubberButtonVariant.primary ||
          RubberButtonVariant.link => theme.primary,
          RubberButtonVariant.secondary ||
          RubberButtonVariant.ghost => theme.secondary,
          RubberButtonVariant.outline => theme.surface,
          RubberButtonVariant.destructive => theme.destructive,
        };

    final leading = widget.loading
        ? RubberSpinner(
            size: m.icon,
            color: variant == RubberButtonVariant.primary
                ? RubberColor.frost
                : theme.primary,
          )
        : widget.leading;

    Widget label = DefaultTextStyle.merge(
      style: TextStyle(
        fontSize: m.font,
        fontWeight: FontWeight.w600,
        height: 1.2,
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: m.icon),
        child: widget.child,
      ),
    );
    if (widget.size == RubberButtonSize.icon) {
      label = SizedBox.square(
        dimension: m.icon,
        child: Center(child: widget.loading ? leading : label),
      );
    } else if (leading != null || widget.trailing != null) {
      label = Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (leading != null) ...[
            IconTheme.merge(
              data: IconThemeData(size: m.icon),
              child: leading,
            ),
            SizedBox(width: m.gap),
          ],
          Flexible(child: label),
          if (widget.trailing != null) ...[
            SizedBox(width: m.gap),
            IconTheme.merge(
              data: IconThemeData(size: m.icon),
              child: widget.trailing!,
            ),
          ],
        ],
      );
    }

    Widget visual;
    if (variant == RubberButtonVariant.link) {
      final ink = theme.glow ? color.colors.first : color.deep;
      visual = Padding(
        padding: EdgeInsets.symmetric(vertical: m.padding.vertical / 4),
        child: _TwangUnderline(
          color: ink,
          hovered: _hovered && _enabled,
          register: (f) => _twang = f,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: ink),
            child: IconTheme.merge(
              data: IconThemeData(color: ink),
              child: label,
            ),
          ),
        ),
      );
    } else {
      final ghost = variant == RubberButtonVariant.ghost;
      final outline = variant == RubberButtonVariant.outline;
      final rest = ghost ? 0.0 : (outline ? 0.55 : 1.0);
      final target = _hovered && _enabled && (ghost || outline) ? 1.0 : rest;
      final quiet =
          variant == RubberButtonVariant.secondary || ghost || outline;
      visual = TweenAnimationBuilder<double>(
        tween: Tween(end: target),
        duration: const Duration(milliseconds: 170),
        builder: (context, opacity, child) => RubberBody(
          controller: _body,
          color: color,
          padding: m.padding,
          circle: widget.pill,
          borderRadius: widget.size == RubberButtonSize.sm
              ? theme.radius * 0.75
              : null,
          texture: widget.texture ?? (quiet ? RubberTexture.none : null),
          finish: widget.finish,
          elevation: ghost ? opacity : (outline ? 0.6 : 1),
          interactive: _enabled,
          focused: _focused,
          surfaceOpacity: opacity,
          child: child,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(0, m.minHeight - m.padding.vertical),
          ),
          child: Center(
            widthFactor: widget.expand ? null : 1,
            heightFactor: 1,
            child: label,
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      enabled: _enabled,
      label:
          widget.semanticLabel ??
          (widget.size == RubberButtonSize.icon ? widget.tooltip : null),
      hint: widget.size == RubberButtonSize.icon ? null : widget.tooltip,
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
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled && widget.onPressed != null
              ? () {
                  _twang?.call();
                  widget.onPressed!();
                }
              : null,
          onLongPress: _enabled ? widget.onLongPress : null,
          child: RubberAnimatedFade(
            opacity: _enabled || widget.loading ? 1 : 0.5,
            duration: const Duration(milliseconds: 150),
            child: visual,
          ),
        ),
      ),
    );
  }
}

/// An underline that behaves like a plucked rubber band: it twangs when
/// hovered or pressed and rings down to straight.
class _TwangUnderline extends StatefulWidget {
  const _TwangUnderline({
    required this.child,
    required this.color,
    required this.hovered,
    required this.register,
  });

  final Widget child;
  final Color color;
  final bool hovered;
  final ValueChanged<VoidCallback> register;

  @override
  State<_TwangUnderline> createState() => _TwangUnderlineState();
}

class _TwangUnderlineState extends State<_TwangUnderline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    widget.register(_pluck);
  }

  void _pluck() => _c.forward(from: 0);

  @override
  void didUpdateWidget(_TwangUnderline oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.register(_pluck);
    if (widget.hovered && !oldWidget.hovered) _pluck();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _UnderlinePainter(_c, widget.color, widget.hovered),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: widget.child,
      ),
    );
  }
}

class _UnderlinePainter extends CustomPainter {
  _UnderlinePainter(this.anim, this.color, this.visible) : super(repaint: anim);

  final Animation<double> anim;
  final Color color;
  final bool visible;

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final ringing = anim.isAnimating;
    if (!visible && !ringing) return;
    final amp = 3.2 * math.exp(-5 * t) * math.cos(t * 38) * (1 - t);
    final y = size.height - 2;
    final path = Path()..moveTo(0, y);
    const steps = 24;
    for (var i = 1; i <= steps; i++) {
      final x = size.width * i / steps;
      path.lineTo(x, y + amp * math.sin(math.pi * i / steps));
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: visible ? 1 : (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_UnderlinePainter old) =>
      old.color != color || old.visible != visible;
}
