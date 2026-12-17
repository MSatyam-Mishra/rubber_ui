import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'slime_body.dart';
import 'slime_color.dart';
import 'slime_surface.dart';
import 'slime_theme.dart';

/// Which side of its anchor a floating panel opens on.
enum SlimeSide { top, bottom, left, right }

/// How a floating panel lines up with its anchor along that side.
enum SlimeAlign { start, center, end }

/// Convenience for opening and closing anchored overlays.
extension SlimeMenuControllerToggle on MenuController {
  /// Opens the overlay if it is closed, closes it otherwise.
  void toggle({Offset? position}) => isOpen ? close() : open(position: position);
}

/// Where a floating panel goes next to an anchor.
@immutable
class SlimePlacement {
  const SlimePlacement(this.offset, this.side);

  /// Top-left corner of the panel, in overlay coordinates.
  final Offset offset;

  /// The side actually used (it flips when there is not enough room).
  final SlimeSide side;

  /// Places a [panel] of the given size next to [anchor] inside [overlay],
  /// flipping to the opposite side when it does not fit and clamping it to
  /// stay [margin] away from the overlay's edges.
  static SlimePlacement compute({
    required Rect anchor,
    required Size panel,
    required Size overlay,
    SlimeSide side = SlimeSide.bottom,
    SlimeAlign align = SlimeAlign.center,
    double gap = 6,
    double margin = 8,
    bool flip = true,
  }) {
    var s = side;
    if (flip) {
      final below = overlay.height - margin - (anchor.bottom + gap);
      final above = anchor.top - gap - margin;
      final after = overlay.width - margin - (anchor.right + gap);
      final before = anchor.left - gap - margin;
      switch (side) {
        case SlimeSide.bottom:
          if (panel.height > below && above > below) s = SlimeSide.top;
        case SlimeSide.top:
          if (panel.height > above && below > above) s = SlimeSide.bottom;
        case SlimeSide.right:
          if (panel.width > after && before > after) s = SlimeSide.left;
        case SlimeSide.left:
          if (panel.width > before && after > before) s = SlimeSide.right;
      }
    }
    double x, y;
    if (s == SlimeSide.top || s == SlimeSide.bottom) {
      y = s == SlimeSide.bottom ? anchor.bottom + gap : anchor.top - gap - panel.height;
      x = switch (align) {
        SlimeAlign.start => anchor.left,
        SlimeAlign.center => anchor.center.dx - panel.width / 2,
        SlimeAlign.end => anchor.right - panel.width,
      };
    } else {
      x = s == SlimeSide.right ? anchor.right + gap : anchor.left - gap - panel.width;
      y = switch (align) {
        SlimeAlign.start => anchor.top,
        SlimeAlign.center => anchor.center.dy - panel.height / 2,
        SlimeAlign.end => anchor.bottom - panel.height,
      };
    }
    x = x.clamp(margin, math.max(margin, overlay.width - margin - panel.width));
    y = y.clamp(margin, math.max(margin, overlay.height - margin - panel.height));
    return SlimePlacement(Offset(x, y), s);
  }
}

/// Builds the floating panel of a [SlimeAnchor].
typedef SlimeAnchorOverlayBuilder = Widget Function(BuildContext context, MenuController controller);

/// Anchors a floating panel (popover, menu, select list, hover card) to a
/// widget.
///
/// Built on [RawMenuAnchor], so it gets outside-tap dismissal, Escape to
/// close, nested submenus (a [SlimeAnchor] inside another's panel becomes
/// its submenu) and a [MenuController] for opening and closing. On top of
/// that it positions the panel on [side] of the anchor (flipping when it
/// does not fit), and pops it open like rubber: the panel grows out of the
/// anchor, overshoots and wobbles, then shrinks away when closed.
///
/// [overlayBuilder] returns the panel itself, usually a [SlimePanel]; do
/// not position it.
class SlimeAnchor extends StatefulWidget {
  const SlimeAnchor({
    super.key,
    required this.overlayBuilder,
    this.controller,
    this.builder,
    this.child,
    this.side = SlimeSide.bottom,
    this.align = SlimeAlign.start,
    this.gap = 6,
    this.margin = 8,
    this.flip = true,
    this.matchAnchorWidth = false,
    this.consumeOutsideTaps = false,
    this.useRootOverlay = false,
    this.childFocusNode,
    this.onOpen,
    this.onClose,
    this.shortcuts = const <ShortcutActivator, Intent>{},
    this.animate = true,
    this.closeOnOutsideTap = true,
  });

  final SlimeAnchorOverlayBuilder overlayBuilder;

  /// Opens and closes the panel. One is created when omitted.
  final MenuController? controller;

  /// Builds the anchor; it gets the [MenuController] (call `controller.toggle()`
  /// from a button). Falls back to [child].
  final RawMenuAnchorChildBuilder? builder;
  final Widget? child;

  final SlimeSide side;
  final SlimeAlign align;

  /// Space between the anchor and the panel.
  final double gap;

  /// Minimum space between the panel and the edges of the overlay.
  final double margin;

  /// Flip to the opposite side when the panel does not fit.
  final bool flip;

  /// Make the panel at least as wide as the anchor (selects, comboboxes).
  final bool matchAnchorWidth;

  /// Whether the tap that closes the panel is swallowed.
  final bool consumeOutsideTaps;
  final bool useRootOverlay;

  /// Focus node of the anchor's button, so focus can return to it.
  final FocusNode? childFocusNode;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  /// Extra shortcuts active while focus is inside the panel (Escape always
  /// closes it). Menus add arrow-key traversal here.
  final Map<ShortcutActivator, Intent> shortcuts;

  /// Pop the panel open and closed (otherwise it appears instantly).
  final bool animate;

  /// Close when the user taps outside the anchor and its panel(s).
  final bool closeOnOutsideTap;

  @override
  State<SlimeAnchor> createState() => _SlimeAnchorState();
}

class _SlimeAnchorState extends State<SlimeAnchor> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    reverseDuration: const Duration(milliseconds: 150),
  );
  MenuController? _internal;

  MenuController get _controller => widget.controller ?? (_internal ??= MenuController());

  bool get _animate => widget.animate && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  void _openRequested(Offset? position, VoidCallback showOverlay) {
    showOverlay();
    if (_animate) {
      if (_anim.status != AnimationStatus.reverse) _anim.value = 0;
      _anim.forward();
    } else {
      _anim.value = 1;
    }
  }

  void _closeRequested(VoidCallback hideOverlay) {
    if (!_animate || _anim.isDismissed) {
      _anim.value = 0;
      hideOverlay();
      return;
    }
    _anim.reverse().then((_) {
      if (mounted && _anim.isDismissed) hideOverlay();
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawMenuAnchor(
      controller: _controller,
      childFocusNode: widget.childFocusNode,
      consumeOutsideTaps: widget.consumeOutsideTaps,
      useRootOverlay: widget.useRootOverlay,
      onOpen: widget.onOpen,
      onClose: widget.onClose,
      onOpenRequested: _openRequested,
      onCloseRequested: _closeRequested,
      builder: widget.builder,
      overlayBuilder: (context, info) {
        var anchor = info.anchorRect;
        if (info.position != null) anchor = (anchor.topLeft + info.position!) & Size.zero;
        return Positioned.fill(
          child: Flow(
            delegate: _FloatingDelegate(
              anchor: anchor,
              side: widget.side,
              align: info.position != null ? SlimeAlign.start : widget.align,
              gap: info.position != null ? 2 : widget.gap,
              margin: widget.margin,
              flip: widget.flip,
              minWidth: widget.matchAnchorWidth ? info.anchorRect.width : 0,
              animation: _anim,
            ),
            children: [
              TapRegion(
                groupId: info.tapRegionGroupId,
                onTapOutside: widget.closeOnOutsideTap ? (_) => _controller.close() : null,
                child: Shortcuts(
                  shortcuts: <ShortcutActivator, Intent>{
                    const SingleActivator(LogicalKeyboardKey.escape): const DismissIntent(),
                    ...widget.shortcuts,
                  },
                  child: Builder(builder: (context) => widget.overlayBuilder(context, _controller)),
                ),
              ),
            ],
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _FloatingDelegate extends FlowDelegate {
  _FloatingDelegate({
    required this.anchor,
    required this.side,
    required this.align,
    required this.gap,
    required this.margin,
    required this.flip,
    required this.minWidth,
    required this.animation,
  }) : super(repaint: animation);

  final Rect anchor;
  final SlimeSide side;
  final SlimeAlign align;
  final double gap;
  final double margin;
  final bool flip;
  final double minWidth;
  final Animation<double> animation;

  bool get _vertical => side == SlimeSide.top || side == SlimeSide.bottom;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    final size = constraints.biggest;
    final double maxW, maxH;
    if (_vertical) {
      maxW = size.width - 2 * margin;
      maxH = flip
          ? math.max(anchor.top, size.height - anchor.bottom) - gap - margin
          : (side == SlimeSide.bottom ? size.height - anchor.bottom : anchor.top) - gap - margin;
    } else {
      maxW = flip
          ? math.max(anchor.left, size.width - anchor.right) - gap - margin
          : (side == SlimeSide.right ? size.width - anchor.right : anchor.left) - gap - margin;
      maxH = size.height - 2 * margin;
    }
    final w = math.max(0.0, maxW), h = math.max(0.0, maxH);
    return BoxConstraints(minWidth: math.min(minWidth, w), maxWidth: w, maxHeight: h);
  }

  /// Rubber pop: grows out of the anchor with a damped wobble, different
  /// along and across the opening direction so it jiggles like jelly.
  static double _elastic(double v, double freq, double decay) =>
      1 - math.exp(-decay * v) * math.cos(freq * v) * (1 - v);

  @override
  void paintChildren(FlowPaintingContext context) {
    final childSize = context.getChildSize(0);
    if (childSize == null) return;
    final place = SlimePlacement.compute(
      anchor: anchor,
      panel: childSize,
      overlay: context.size,
      side: side,
      align: align,
      gap: gap,
      margin: margin,
      flip: flip,
    );
    final r = place.offset & childSize;
    final origin = switch (place.side) {
      SlimeSide.bottom => Offset(anchor.center.dx.clamp(r.left, r.right), r.top),
      SlimeSide.top => Offset(anchor.center.dx.clamp(r.left, r.right), r.bottom),
      SlimeSide.right => Offset(r.left, anchor.center.dy.clamp(r.top, r.bottom)),
      SlimeSide.left => Offset(r.right, anchor.center.dy.clamp(r.top, r.bottom)),
    };
    final v = animation.value;
    double sx, sy, opacity;
    if (animation.status == AnimationStatus.reverse) {
      sx = sy = 0.72 + 0.28 * v;
      opacity = v;
    } else {
      final along = 0.3 + 0.7 * _elastic(v, 10, 5.5);
      final across = 0.62 + 0.38 * _elastic(v, 8, 4.5);
      final vertical = place.side == SlimeSide.top || place.side == SlimeSide.bottom;
      sx = vertical ? across : along;
      sy = vertical ? along : across;
      opacity = (v * 5).clamp(0.0, 1.0);
    }
    final m = Matrix4.diagonal3Values(sx, sy, 1)
      ..setTranslationRaw(origin.dx + (r.left - origin.dx) * sx, origin.dy + (r.top - origin.dy) * sy, 0);
    context.paintChild(0, transform: m, opacity: opacity);
  }

  @override
  bool shouldRelayout(_FloatingDelegate oldDelegate) =>
      oldDelegate.anchor != anchor ||
      oldDelegate.side != side ||
      oldDelegate.gap != gap ||
      oldDelegate.margin != margin ||
      oldDelegate.flip != flip ||
      oldDelegate.minWidth != minWidth;

  @override
  bool shouldRepaint(_FloatingDelegate oldDelegate) =>
      shouldRelayout(oldDelegate) || oldDelegate.align != align || oldDelegate.animation != animation;
}

/// The rubber container used for floating panels: popovers, menus, select
/// lists, hover cards. Wobbles when it pops open.
class SlimePanel extends StatelessWidget {
  const SlimePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(6),
    this.color,
    this.width,
    this.borderRadius,
    this.texture,
    this.finish,
    this.elevation = 2,
    this.squishiness = 0.6,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Defaults to the theme's surface.
  final SlimeColor? color;

  /// Fixed width; otherwise the panel sizes to its content.
  final double? width;
  final double? borderRadius;
  final SlimeTexture? texture;
  final SlimeFinish? finish;
  final double elevation;
  final double squishiness;

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    Widget panel = SlimeBody(
      color: color ?? theme.surface,
      elevation: elevation,
      borderRadius: borderRadius ?? theme.radius,
      padding: padding,
      texture: texture,
      finish: finish,
      squishiness: squishiness,
      entrance: SlimeEntrance.jiggle,
      child: DefaultTextStyle.merge(style: theme.textStyle.copyWith(color: (color ?? theme.surface).on), child: child),
    );
    if (width != null) panel = SizedBox(width: width, child: panel);
    return panel;
  }
}
