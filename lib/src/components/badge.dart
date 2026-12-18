import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/slime_body.dart';
import '../foundation/slime_color.dart';
import '../foundation/slime_surface.dart';
import '../foundation/slime_theme.dart';

/// Visual style of a [SlimeBadge].
enum SlimeBadgeVariant {
  /// Holographic primary rubber.
  primary,

  /// Quiet lilac (light) / dusk (dark) rubber without texture.
  secondary,

  /// A small well pressed into the page instead of raised rubber.
  outline,

  /// Cherry rubber.
  destructive,

  /// Lime rubber.
  success,

  /// Honey rubber.
  warning,
}

/// A small capsule of rubber that labels, counts or flags something.
///
/// When its content changes (for example a count goes up) the badge splats:
/// it pops bigger, stretches tall, lands and wobbles. A count going down
/// gives a smaller jiggle. Give it [onPressed] to make it a focusable,
/// pressable rubber chip.
///
/// ```dart
/// SlimeBadge(child: Text('$unread'))
/// SlimeBadge(variant: SlimeBadgeVariant.success, leading: SlimeIcon(SlimeIcons.check), child: Text('Verified'))
/// SlimeBadge.dot(semanticLabel: 'New messages')
/// ```
class SlimeBadge extends StatefulWidget {
  const SlimeBadge({
    super.key,
    required Widget this.child,
    this.variant = SlimeBadgeVariant.primary,
    this.leading,
    this.onPressed,
    this.value,
    this.color,
    this.texture,
    this.ringColor,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  })  : size = 10,
        _dot = false;

  /// A small rubber dot for "something new" markers, e.g. on a bell icon.
  ///
  /// It pops in with an elastic bounce when it first appears. Defaults to the
  /// destructive variant and a ring in the page color, so it reads well on
  /// top of other widgets.
  const SlimeBadge.dot({
    super.key,
    this.variant = SlimeBadgeVariant.destructive,
    this.size = 10,
    this.value,
    this.color,
    this.ringColor,
    this.semanticLabel,
  })  : child = null,
        leading = null,
        onPressed = null,
        texture = null,
        focusNode = null,
        autofocus = false,
        _dot = true;

  /// Content (usually a short [Text]). Null only for [SlimeBadge.dot].
  final Widget? child;
  final SlimeBadgeVariant variant;

  /// Icon (or any small widget) before the content.
  final Widget? leading;

  /// Makes the badge focusable and pressable. Null = plain display badge.
  final VoidCallback? onPressed;

  /// Identifies what the badge shows (e.g. a count). Whenever it changes the
  /// badge splats. When null, the text of a [Text] child is compared instead.
  final Object? value;

  /// Overrides the variant's rubber.
  final SlimeColor? color;
  final SlimeTexture? texture;

  /// Solid ring around the badge, to separate it from what it overlaps.
  /// Defaults to the page background for [SlimeBadge.dot], none otherwise.
  final Color? ringColor;

  /// Diameter of a [SlimeBadge.dot].
  final double size;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  final bool _dot;

  @override
  State<SlimeBadge> createState() => _SlimeBadgeState();
}

class _SlimeBadgeState extends State<SlimeBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 720));
  final SlimeController _body = SlimeController();
  bool _focused = false;
  bool _started = false;
  bool _appearing = false;
  double _amp = 0;

  bool get _reduceMotion => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (widget._dot && !_reduceMotion) {
        _appearing = true;
        _pop.forward(from: 0);
      }
    }
  }

  @override
  void didUpdateWidget(SlimeBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = _signature(oldWidget), after = _signature(widget);
    if (before != after && (before != null || after != null)) _bounce(before, after);
  }

  static Object? _signature(SlimeBadge w) {
    if (w.value != null) return w.value;
    final c = w.child;
    if (c is Text) return c.data ?? c.textSpan?.toPlainText();
    return null;
  }

  void _bounce(Object? from, Object? to) {
    if (_reduceMotion) return;
    final a = num.tryParse('$from'), b = num.tryParse('$to');
    final up = a == null || b == null || b > a;
    _appearing = false;
    _amp = up ? 0.34 : 0.17;
    _pop.forward(from: 0);
    if (up) {
      _body.splat(0.9);
    } else {
      _body.jiggle(0.7);
    }
  }

  void _activate() {
    if (widget.onPressed == null) return;
    _body.jiggle(0.9);
    widget.onPressed!();
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  double get _scale {
    final t = _pop.value;
    if (!_pop.isAnimating && t >= 1) return 1;
    if (_appearing) return math.max(0, 1 - math.exp(-6 * t) * math.cos(12 * t));
    return 1 + _amp * math.exp(-5 * t) * math.sin(17 * t);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final variant = widget.variant;
    final color = widget.color ??
        switch (variant) {
          SlimeBadgeVariant.primary => theme.primary,
          SlimeBadgeVariant.secondary => theme.secondary,
          SlimeBadgeVariant.outline => theme.surface,
          SlimeBadgeVariant.destructive => theme.destructive,
          SlimeBadgeVariant.success => theme.success,
          SlimeBadgeVariant.warning => theme.warning,
        };
    final quiet = variant == SlimeBadgeVariant.secondary || variant == SlimeBadgeVariant.outline;
    final outline = variant == SlimeBadgeVariant.outline;
    final enabled = widget.onPressed != null;

    Widget badge;
    if (widget._dot) {
      badge = SizedBox.square(
        dimension: widget.size,
        child: SlimeBody(
          controller: _body,
          circle: true,
          color: color,
          inset: outline,
          texture: SlimeTexture.none,
          elevation: outline ? 0 : 0.45,
          interactive: false,
          ringColor: widget.ringColor ?? theme.background,
          ringWidth: 2,
        ),
      );
    } else {
      Widget label = DefaultTextStyle.merge(
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.2, letterSpacing: 0.1),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        child: widget.child!,
      );
      if (widget.leading != null) {
        label = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTheme.merge(data: const IconThemeData(size: 12.5), child: widget.leading!),
            const SizedBox(width: 4),
            Flexible(child: label),
          ],
        );
      }
      badge = SlimeBody(
        controller: _body,
        circle: true,
        color: color,
        inset: outline,
        texture: widget.texture ?? (quiet ? SlimeTexture.none : null),
        elevation: outline ? 0 : 0.6,
        squishiness: 1.1,
        focused: _focused,
        // A dark well on a dark page needs a faint rim to read as an outline.
        ringColor: widget.ringColor ?? (outline && theme.glow ? color.rim.withValues(alpha: 0.2) : null),
        ringWidth: widget.ringColor != null ? 2 : 1,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: ConstrainedBox(
          // A single digit still reads as a round blob.
          constraints: const BoxConstraints(minWidth: 6),
          child: Center(widthFactor: 1, heightFactor: 1, child: label),
        ),
      );
    }

    badge = AnimatedBuilder(
      animation: _pop,
      builder: (context, child) {
        final s = _scale;
        if ((s - 1).abs() < 1e-3) return child!;
        return Transform.scale(scale: s, child: child);
      },
      child: badge,
    );

    if (!enabled) {
      return Semantics(container: true, label: widget.semanticLabel, child: badge);
    }
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _activate();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: badge,
        ),
      ),
    );
  }
}
