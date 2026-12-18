import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// A small rubber bubble that explains [child].
///
/// It pops out of [child] (growing from the trigger, overshooting and
/// wobbling like the other floating panels) when the pointer rests on it for
/// [waitDuration], when it receives keyboard focus, or after a long-press on
/// touch screens. It hides when the pointer leaves, focus moves away, any
/// pointer goes down, or Escape is pressed. Once one tooltip is showing,
/// moving to the next trigger swaps bubbles instantly.
///
/// The bubble is inverse rubber: dark nebula on light themes, frost on dark
/// ones.
///
/// ```dart
/// RubberTooltip(
///   message: 'Add to library',
///   child: RubberButton.icon(icon: RubberIcon(RubberIcons.plus), semanticLabel: 'Add', onPressed: add),
/// )
/// ```
class RubberTooltip extends StatefulWidget {
  const RubberTooltip({
    super.key,
    required this.child,
    this.message,
    this.content,
    this.side = RubberSide.top,
    this.align = RubberAlign.center,
    this.gap = 8,
    this.waitDuration = const Duration(milliseconds: 500),
    this.exitDuration = const Duration(milliseconds: 100),
    this.showDuration = const Duration(milliseconds: 1500),
    this.enabled = true,
    this.maxWidth = 280,
    this.color,
    this.texture,
    this.semanticLabel,
  }) : assert(
         message != null || content != null,
         'RubberTooltip needs a message or content.',
       );

  /// The trigger.
  final Widget child;

  /// Text shown in the bubble. It is also announced as the semantic tooltip
  /// of [child].
  final String? message;

  /// Rich bubble content (e.g. a label and a [RubberKbd]). Replaces [message]
  /// in the bubble; [message] still serves as the semantic tooltip.
  final Widget? content;

  /// Side of [child] the bubble prefers (it flips when there is no room).
  final RubberSide side;
  final RubberAlign align;

  /// Space between [child] and the bubble.
  final double gap;

  /// How long the pointer must rest on [child] before the bubble pops out.
  final Duration waitDuration;

  /// How long the bubble lingers after the pointer leaves.
  final Duration exitDuration;

  /// How long the bubble stays after a touch long-press is released.
  final Duration showDuration;

  /// When false the tooltip never shows (the child still works).
  final bool enabled;

  /// Maximum width of the bubble; longer text wraps.
  final double maxWidth;

  /// Rubber of the bubble. Defaults to the inverse of the page: nebula on
  /// light themes, frost on dark ones.
  final RubberColor? color;

  /// Pattern inside the bubble. Defaults to the theme's texture.
  final RubberTexture? texture;

  /// Semantic tooltip for [child] when only [content] is given. Defaults to
  /// [message].
  final String? semanticLabel;

  /// Hides every visible tooltip. Returns whether one was showing.
  static bool dismissAll() {
    final open = _RubberTooltipState._visible.toList();
    for (final tooltip in open) {
      tooltip._hide();
    }
    return open.isNotEmpty;
  }

  @override
  State<RubberTooltip> createState() => _RubberTooltipState();
}

class _RubberTooltipState extends State<RubberTooltip>
    with SingleTickerProviderStateMixin {
  /// Tooltips that are showing (or popping in), in the order they opened.
  static final Set<_RubberTooltipState> _visible = <_RubberTooltipState>{};

  static const Set<PointerDeviceKind> _touchKinds = <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };

  final OverlayPortalController _portal = OverlayPortalController(
    debugLabel: 'RubberTooltip',
  );
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    reverseDuration: const Duration(milliseconds: 150),
  )..addStatusListener(_statusChanged);

  Timer? _timer;
  LongPressGestureRecognizer? _longPress;
  int? _longPressPointer;
  bool _overChild = false;
  bool _overBubble = false;
  bool _hasFocus = false;

  bool get _isVisible => _visible.contains(this);
  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    // Any pointer going down anywhere hides the bubble (it is routed to
    // global routes after the regular hit-test targets).
    GestureBinding.instance.pointerRouter.addGlobalRoute(_globalPointer);
  }

  @override
  void didUpdateWidget(RubberTooltip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && oldWidget.enabled) {
      _timer?.cancel();
      _timer = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _hide();
      });
    }
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_globalPointer);
    _timer?.cancel();
    if (_visible.remove(this) && _visible.isEmpty) {
      FocusManager.instance.removeEarlyKeyEventHandler(_handleEscape);
    }
    _longPress?.dispose();
    _anim.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ show / hide

  void _scheduleShow({bool now = false}) {
    if (!mounted || !widget.enabled) return;
    _timer?.cancel();
    _timer = null;
    if (_isVisible) return;
    final others = _visible.where((t) => t != this).toList();
    for (final other in others) {
      other._hide();
    }
    // Moving from one tooltip to the next skips the delay.
    if (now || others.isNotEmpty || widget.waitDuration <= Duration.zero) {
      _reveal();
    } else {
      _timer = Timer(widget.waitDuration, _reveal);
    }
  }

  void _reveal() {
    _timer?.cancel();
    _timer = null;
    if (!mounted || !widget.enabled) return;
    if (_visible.isEmpty) {
      FocusManager.instance.addEarlyKeyEventHandler(_handleEscape);
    }
    _visible.add(this);
    _portal.show();
    if (_reduceMotion) {
      _anim.value = 1;
    } else if (!_anim.isForwardOrCompleted) {
      // Pop in from nothing, or turn around mid-way if it was popping out.
      if (_anim.status != AnimationStatus.reverse) _anim.value = 0;
      _anim.forward();
    }
  }

  void _hide({Duration delay = Duration.zero}) {
    if (!mounted) return;
    _timer?.cancel();
    _timer = null;
    if (!_isVisible) return;
    if (delay > Duration.zero) {
      _timer = Timer(delay, _hide);
      return;
    }
    _visible.remove(this);
    if (_visible.isEmpty) {
      FocusManager.instance.removeEarlyKeyEventHandler(_handleEscape);
    }
    if (_reduceMotion || _anim.isDismissed) {
      _anim.value = 0;
      if (_portal.isShowing) _portal.hide();
    } else {
      _anim.reverse();
    }
  }

  void _statusChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        !_isVisible &&
        _portal.isShowing) {
      _portal.hide();
    }
  }

  static KeyEventResult _handleEscape(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        _visible.isNotEmpty) {
      return RubberTooltip.dismissAll()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    return KeyEventResult.ignored;
  }

  // ---------------------------------------------------------------- inputs

  void _globalPointer(PointerEvent event) {
    if (event is! PointerDownEvent || event.pointer == _longPressPointer) {
      return;
    }
    if (_timer == null && !_isVisible) return;
    _hide();
  }

  void _pointerDown(PointerDownEvent event) {
    if (!widget.enabled || !_touchKinds.contains(event.kind)) return;
    final recognizer = _longPress ??=
        LongPressGestureRecognizer(
            debugOwner: this,
            supportedDevices: _touchKinds,
          )
          ..onLongPress = _longPressed
          ..onLongPressUp = _longPressReleased
          ..onLongPressCancel = () => _longPressPointer = null;
    _longPressPointer = event.pointer;
    recognizer.addPointer(event);
  }

  void _longPressed() {
    if (!mounted) return;
    Feedback.forLongPress(context);
    _scheduleShow(now: true);
  }

  void _longPressReleased() {
    _longPressPointer = null;
    _hide(delay: widget.showDuration);
  }

  void _focusChanged(bool focused) {
    if (focused == _hasFocus) return;
    _hasFocus = focused;
    if (focused) {
      // Keyboard focus shows the bubble right away; a click that focuses the
      // child is already handled by hover.
      if (!_overChild &&
          FocusManager.instance.highlightMode ==
              FocusHighlightMode.traditional) {
        _scheduleShow(now: true);
      }
    } else if (!_overChild && !_overBubble) {
      _hide();
    }
  }

  void _enterChild(PointerEnterEvent event) {
    _overChild = true;
    _scheduleShow();
  }

  void _exitChild(PointerExitEvent event) {
    _overChild = false;
    if (!_overBubble) _hide(delay: widget.exitDuration);
  }

  void _enterBubble(PointerEnterEvent event) {
    _overBubble = true;
    if (_isVisible) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _exitBubble(PointerExitEvent event) {
    _overBubble = false;
    if (!_overChild) _hide(delay: widget.exitDuration);
  }

  // ----------------------------------------------------------------- build

  String? get _semantic => widget.semanticLabel ?? widget.message;

  Widget _buildBubble(BuildContext context, OverlayChildLayoutInfo info) {
    if (info.childPaintTransform.determinant() == 0) {
      return const SizedBox.shrink();
    }
    final anchor = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    final theme = RubberTheme.of(context);
    final color =
        widget.color ?? (theme.glow ? RubberColor.frost : RubberColor.nebula);

    Widget content = widget.content ?? Text(widget.message!);
    content = DefaultTextStyle(
      style: theme.textStyle.copyWith(
        fontSize: 12.5,
        height: 1.35,
        fontWeight: FontWeight.w500,
        color: color.on,
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: 14, color: color.on),
        child: content,
      ),
    );
    // The trigger already carries the semantic tooltip.
    if (_semantic != null) content = ExcludeSemantics(child: content);

    final bubble = MouseRegion(
      onEnter: _enterBubble,
      onExit: _exitBubble,
      child: RubberBody(
        color: color,
        texture: widget.texture,
        borderRadius: math.min(theme.radius, 11),
        elevation: 1.3,
        squishiness: 0.75,
        entrance: RubberEntrance.jiggle,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        child: content,
      ),
    );

    return Positioned.fill(
      child: Flow(
        delegate: _BubbleFlow(
          anchor: anchor,
          side: widget.side,
          align: widget.align,
          gap: widget.gap,
          maxWidth: widget.maxWidth,
          animation: _anim,
        ),
        children: [bubble],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget result = widget.child;
    final semantic = _semantic;
    if (semantic != null) result = Semantics(tooltip: semantic, child: result);
    result = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: _focusChanged,
      child: MouseRegion(
        onEnter: _enterChild,
        onExit: _exitChild,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _pointerDown,
          child: result,
        ),
      ),
    );
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      overlayChildBuilder: _buildBubble,
      child: result,
    );
  }
}

/// Places the bubble next to its trigger and pops it open like rubber: it
/// grows out of the trigger with a damped wobble that differs along and
/// across the opening direction (the same motion as [RubberAnchor] panels).
class _BubbleFlow extends FlowDelegate {
  _BubbleFlow({
    required this.anchor,
    required this.side,
    required this.align,
    required this.gap,
    required this.maxWidth,
    required this.animation,
  }) : super(repaint: animation);

  static const double _margin = 8;

  final Rect anchor;
  final RubberSide side;
  final RubberAlign align;
  final double gap;
  final double maxWidth;
  final Animation<double> animation;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    final size = constraints.biggest;
    return BoxConstraints(
      maxWidth: math.max(0.0, math.min(maxWidth, size.width - 2 * _margin)),
      maxHeight: math.max(0.0, size.height - 2 * _margin),
    );
  }

  static double _elastic(double v, double freq, double decay) =>
      1 - math.exp(-decay * v) * math.cos(freq * v) * (1 - v);

  @override
  void paintChildren(FlowPaintingContext context) {
    final childSize = context.getChildSize(0);
    if (childSize == null) return;
    final place = RubberPlacement.compute(
      anchor: anchor,
      panel: childSize,
      overlay: context.size,
      side: side,
      align: align,
      gap: gap,
      margin: _margin,
    );
    final r = place.offset & childSize;
    final origin = switch (place.side) {
      RubberSide.bottom => Offset(
        anchor.center.dx.clamp(r.left, r.right),
        r.top,
      ),
      RubberSide.top => Offset(
        anchor.center.dx.clamp(r.left, r.right),
        r.bottom,
      ),
      RubberSide.right => Offset(
        r.left,
        anchor.center.dy.clamp(r.top, r.bottom),
      ),
      RubberSide.left => Offset(
        r.right,
        anchor.center.dy.clamp(r.top, r.bottom),
      ),
    };
    final v = animation.value;
    double sx, sy, opacity;
    if (animation.status == AnimationStatus.reverse) {
      sx = sy = 0.72 + 0.28 * v;
      opacity = v;
    } else {
      final along = 0.3 + 0.7 * _elastic(v, 10, 5.5);
      final across = 0.62 + 0.38 * _elastic(v, 8, 4.5);
      final vertical =
          place.side == RubberSide.top || place.side == RubberSide.bottom;
      sx = vertical ? across : along;
      sy = vertical ? along : across;
      opacity = (v * 5).clamp(0.0, 1.0);
    }
    final m = Matrix4.diagonal3Values(sx, sy, 1)
      ..setTranslationRaw(
        origin.dx + (r.left - origin.dx) * sx,
        origin.dy + (r.top - origin.dy) * sy,
        0,
      );
    context.paintChild(0, transform: m, opacity: opacity);
  }

  @override
  bool shouldRelayout(_BubbleFlow oldDelegate) =>
      oldDelegate.maxWidth != maxWidth;

  @override
  bool shouldRepaint(_BubbleFlow oldDelegate) =>
      oldDelegate.anchor != anchor ||
      oldDelegate.side != side ||
      oldDelegate.align != align ||
      oldDelegate.gap != gap ||
      oldDelegate.animation != animation;
}
