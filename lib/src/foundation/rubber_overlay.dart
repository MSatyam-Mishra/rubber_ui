import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'rubber_body.dart';
import 'rubber_color.dart';
import 'rubber_surface.dart';
import 'rubber_theme.dart';

/// Which side of its anchor a floating panel opens on.
enum RubberSide { top, bottom, left, right }

/// How a floating panel lines up with its anchor along that side.
enum RubberAlign { start, center, end }

/// Convenience for opening and closing anchored overlays.
extension RubberMenuControllerToggle on MenuController {
  /// Opens the overlay if it is closed, closes it otherwise.
  void toggle({Offset? position}) =>
      isOpen ? close() : open(position: position);
}

/// Where a floating panel goes next to an anchor.
@immutable
class RubberPlacement {
  const RubberPlacement(this.offset, this.side);

  /// Top-left corner of the panel, in overlay coordinates.
  final Offset offset;

  /// The side actually used (it flips when there is not enough room).
  final RubberSide side;

  /// Places a [panel] of the given size next to [anchor] inside [overlay],
  /// flipping to the opposite side when it does not fit and clamping it to
  /// stay [margin] away from the overlay's edges.
  static RubberPlacement compute({
    required Rect anchor,
    required Size panel,
    required Size overlay,
    RubberSide side = RubberSide.bottom,
    RubberAlign align = RubberAlign.center,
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
        case RubberSide.bottom:
          if (panel.height > below && above > below) s = RubberSide.top;
        case RubberSide.top:
          if (panel.height > above && below > above) s = RubberSide.bottom;
        case RubberSide.right:
          if (panel.width > after && before > after) s = RubberSide.left;
        case RubberSide.left:
          if (panel.width > before && after > before) s = RubberSide.right;
      }
    }
    double x, y;
    if (s == RubberSide.top || s == RubberSide.bottom) {
      y = s == RubberSide.bottom
          ? anchor.bottom + gap
          : anchor.top - gap - panel.height;
      x = switch (align) {
        RubberAlign.start => anchor.left,
        RubberAlign.center => anchor.center.dx - panel.width / 2,
        RubberAlign.end => anchor.right - panel.width,
      };
    } else {
      x = s == RubberSide.right
          ? anchor.right + gap
          : anchor.left - gap - panel.width;
      y = switch (align) {
        RubberAlign.start => anchor.top,
        RubberAlign.center => anchor.center.dy - panel.height / 2,
        RubberAlign.end => anchor.bottom - panel.height,
      };
    }
    x = x.clamp(margin, math.max(margin, overlay.width - margin - panel.width));
    y = y.clamp(
      margin,
      math.max(margin, overlay.height - margin - panel.height),
    );
    return RubberPlacement(Offset(x, y), s);
  }
}

/// Builds the floating panel of a [RubberAnchor].
typedef RubberAnchorOverlayBuilder = Widget Function(
  BuildContext context,
  MenuController controller,
);

/// Anchors a floating panel (popover, menu, select list, hover card) to a
/// widget.
///
/// Built on [RawMenuAnchor], so it gets outside-tap dismissal, Escape to
/// close, nested submenus (a [RubberAnchor] inside another's panel becomes
/// its submenu) and a [MenuController] for opening and closing. On top of
/// that it positions the panel on [side] of the anchor (flipping when it
/// does not fit), and pops it open like rubber: the panel grows out of the
/// anchor, overshoots and wobbles, then shrinks away when closed.
///
/// [overlayBuilder] returns the panel itself, usually a [RubberPanel]; do
/// not position it.
class RubberAnchor extends StatefulWidget {
  const RubberAnchor({
    super.key,
    required this.overlayBuilder,
    this.controller,
    this.builder,
    this.child,
    this.side = RubberSide.bottom,
    this.align = RubberAlign.start,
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

  final RubberAnchorOverlayBuilder overlayBuilder;

  /// Opens and closes the panel. One is created when omitted.
  final MenuController? controller;

  /// Builds the anchor; it gets the [MenuController] (call `controller.toggle()`
  /// from a button). Falls back to [child].
  final RawMenuAnchorChildBuilder? builder;
  final Widget? child;

  final RubberSide side;
  final RubberAlign align;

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
  State<RubberAnchor> createState() => _RubberAnchorState();
}

class _RubberAnchorState extends State<RubberAnchor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    reverseDuration: const Duration(milliseconds: 150),
  );
  MenuController? _internal;

  MenuController get _controller =>
      widget.controller ?? (_internal ??= MenuController());

  bool get _animate =>
      widget.animate &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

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
        if (info.position != null) {
          anchor = (anchor.topLeft + info.position!) & Size.zero;
        }
        return Positioned.fill(
          child: Flow(
            delegate: _FloatingDelegate(
              anchor: anchor,
              side: widget.side,
              align: info.position != null ? RubberAlign.start : widget.align,
              gap: info.position != null ? 2 : widget.gap,
              margin: widget.margin,
              flip: widget.flip,
              minWidth: widget.matchAnchorWidth ? info.anchorRect.width : 0,
              animation: _anim,
            ),
            children: [
              TapRegion(
                groupId: info.tapRegionGroupId,
                onTapOutside: widget.closeOnOutsideTap
                    ? (_) => _controller.close()
                    : null,
                child: Shortcuts(
                  shortcuts: <ShortcutActivator, Intent>{
                    const SingleActivator(LogicalKeyboardKey.escape):
                        const DismissIntent(),
                    ...widget.shortcuts,
                  },
                  child: Builder(
                    builder: (context) =>
                        widget.overlayBuilder(context, _controller),
                  ),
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
  final RubberSide side;
  final RubberAlign align;
  final double gap;
  final double margin;
  final bool flip;
  final double minWidth;
  final Animation<double> animation;

  bool get _vertical => side == RubberSide.top || side == RubberSide.bottom;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    final size = constraints.biggest;
    final double maxW, maxH;
    if (_vertical) {
      maxW = size.width - 2 * margin;
      maxH = flip
          ? math.max(anchor.top, size.height - anchor.bottom) - gap - margin
          : (side == RubberSide.bottom
                    ? size.height - anchor.bottom
                    : anchor.top) -
                gap -
                margin;
    } else {
      maxW = flip
          ? math.max(anchor.left, size.width - anchor.right) - gap - margin
          : (side == RubberSide.right
                    ? size.width - anchor.right
                    : anchor.left) -
                gap -
                margin;
      maxH = size.height - 2 * margin;
    }
    final w = math.max(0.0, maxW), h = math.max(0.0, maxH);
    return BoxConstraints(
      minWidth: math.min(minWidth, w),
      maxWidth: w,
      maxHeight: h,
    );
  }

  /// Rubber pop: grows out of the anchor with a damped wobble, different
  /// along and across the opening direction so it jiggles like jelly.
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
      margin: margin,
      flip: flip,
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
  bool shouldRelayout(_FloatingDelegate oldDelegate) =>
      oldDelegate.anchor != anchor ||
      oldDelegate.side != side ||
      oldDelegate.gap != gap ||
      oldDelegate.margin != margin ||
      oldDelegate.flip != flip ||
      oldDelegate.minWidth != minWidth;

  @override
  bool shouldRepaint(_FloatingDelegate oldDelegate) =>
      shouldRelayout(oldDelegate) ||
      oldDelegate.align != align ||
      oldDelegate.animation != animation;
}

/// The rubber container used for floating panels: popovers, menus, select
/// lists, hover cards. Wobbles when it pops open.
class RubberPanel extends StatelessWidget {
  const RubberPanel({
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
  final RubberColor? color;

  /// Fixed width; otherwise the panel sizes to its content.
  final double? width;
  final double? borderRadius;
  final RubberTexture? texture;
  final RubberFinish? finish;
  final double elevation;
  final double squishiness;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    Widget panel = RubberBody(
      color: color ?? theme.surface,
      elevation: elevation,
      borderRadius: borderRadius ?? theme.radius,
      padding: padding,
      texture: texture,
      finish: finish,
      squishiness: squishiness,
      entrance: RubberEntrance.jiggle,
      child: DefaultTextStyle.merge(
        style: theme.textStyle.copyWith(color: (color ?? theme.surface).on),
        child: child,
      ),
    );
    if (width != null) panel = SizedBox(width: width, child: panel);
    return panel;
  }
}
