import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/slime_body.dart';
import '../foundation/slime_color.dart';
import '../foundation/slime_surface.dart';
import '../foundation/slime_theme.dart';

/// Look of a [SlimeToggle] (and of the items of a toggle group).
enum SlimeToggleVariant {
  /// No surface while off (just a hover tint), like shadcn's default toggle.
  standard,

  /// A see-through rubber outline while off.
  outline,
}

/// Size of a [SlimeToggle].
enum SlimeToggleSize { sm, md, lg }

/// A two-state button (pressed or not), e.g. Bold in a text toolbar.
///
/// Off it is a ghost: no surface until hovered. When it is switched on,
/// filled [color] rubber pops in with a splat (it stretches, lands and
/// wobbles) and fades back out when switched off. Activates with tap,
/// Enter or Space.
class SlimeToggle extends StatefulWidget {
  const SlimeToggle({
    super.key,
    required this.pressed,
    required this.onPressedChanged,
    this.icon,
    this.label,
    this.variant = SlimeToggleVariant.standard,
    this.size = SlimeToggleSize.md,
    this.color,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  }) : assert(icon != null || label != null, 'A toggle needs an icon or a label.');

  final bool pressed;

  /// Null disables the toggle.
  final ValueChanged<bool>? onPressedChanged;
  final Widget? icon;
  final Widget? label;
  final SlimeToggleVariant variant;
  final SlimeToggleSize size;

  /// Rubber shown while pressed. Defaults to the theme's primary.
  final SlimeColor? color;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Describes icon-only toggles to screen readers.
  final String? semanticLabel;

  @override
  State<SlimeToggle> createState() => _SlimeToggleState();
}

/// Sizes shared by toggles.
({double height, double padding, double icon, double font, double gap}) _metrics(SlimeToggleSize size) {
  return switch (size) {
    SlimeToggleSize.sm => (height: 32.0, padding: 9.0, icon: 15.0, font: 13.0, gap: 6.0),
    SlimeToggleSize.md => (height: 38.0, padding: 11.0, icon: 16.0, font: 14.0, gap: 7.0),
    SlimeToggleSize.lg => (height: 44.0, padding: 14.0, icon: 18.0, font: 15.0, gap: 8.0),
  };
}

class _SlimeToggleState extends State<SlimeToggle> with TickerProviderStateMixin {
  late final AnimationController _on = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    reverseDuration: const Duration(milliseconds: 160),
    value: widget.pressed ? 1 : 0,
  );
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: 1,
  );
  final SlimeController _body = SlimeController();
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.onPressedChanged != null;

  @override
  void didUpdateWidget(SlimeToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pressed != widget.pressed) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (widget.pressed) {
        _on.forward();
        if (!reduce) _pop.forward(from: 0);
        _body.splat(0.55);
      } else {
        _on.reverse();
        _body.jiggle(0.4);
      }
    }
  }

  @override
  void dispose() {
    _on.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!_enabled) return;
    widget.onPressedChanged!(!widget.pressed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final m = _metrics(widget.size);
    final iconOnly = widget.label == null;
    final outline = widget.variant == SlimeToggleVariant.outline;
    final offColor = outline ? theme.surface : theme.secondary;
    final onColor = widget.color ?? theme.primary;

    Widget content;
    final icon = widget.icon == null ? null : IconTheme.merge(data: IconThemeData(size: m.icon), child: widget.icon!);
    final label = widget.label == null
        ? null
        : DefaultTextStyle.merge(
            style: TextStyle(fontSize: m.font, fontWeight: FontWeight.w600, height: 1.2),
            child: widget.label!,
          );
    if (icon != null && label != null) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [icon, SizedBox(width: m.gap), Flexible(child: label)],
      );
    } else {
      content = icon ?? label!;
    }
    final padding = EdgeInsets.symmetric(horizontal: iconOnly ? (m.height - m.icon) / 2 : m.padding);
    content = ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: math.max(0, m.height - padding.horizontal),
        minHeight: m.height,
      ),
      child: Center(widthFactor: 1, heightFactor: 1, child: content),
    );

    final visual = AnimatedBuilder(
      animation: Listenable.merge([_on, _pop]),
      builder: (context, child) {
        final t = Curves.easeOut.transform(_on.value);
        final hover = _hovered && _enabled;
        final rest = outline ? (hover ? 0.85 : 0.5) : (hover ? 0.75 : 0.0);
        final opacity = rest + (1 - rest) * t;
        final v = _pop.value;
        // The pop: a quick swell past full size that rings down.
        final scale = _pop.isAnimating ? 1 + 0.22 * math.sin(v * 13) * math.exp(-5.5 * v) : 1.0;
        return Transform.scale(
          scale: scale,
          child: SlimeBody(
            controller: _body,
            color: SlimeColor.lerp(offColor, onColor, t),
            padding: padding,
            borderRadius: theme.radius * (widget.size == SlimeToggleSize.sm ? 0.6 : 0.7),
            texture: t > 0.5 ? null : SlimeTexture.none,
            elevation: outline ? 0.55 + 0.45 * t : opacity,
            interactive: _enabled,
            focused: _focused,
            surfaceOpacity: opacity,
            child: child,
          ),
        );
      },
      child: content,
    );

    return Semantics(
      button: true,
      toggled: widget.pressed,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _toggle();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? _toggle : null,
          child: AnimatedOpacity(
            opacity: _enabled ? 1 : 0.5,
            duration: const Duration(milliseconds: 150),
            child: visual,
          ),
        ),
      ),
    );
  }
}
