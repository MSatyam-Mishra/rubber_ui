import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_layer.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_theme.dart';
import 'button.dart';

/// Shows a [RubberSheet] (or any widget) in a rubber panel that slides in
/// from [side] of the screen.
///
/// The panel springs in, overshoots so the rubber stretches, and slams into
/// place with its leading edge bulging. Drag it back toward its edge to
/// dismiss it (a quick flick is enough); dragging it the other way meets
/// rubber-band resistance and it wobbles back. Escape and a tap on the
/// barrier close it too.
///
/// [size] is the width of a left / right sheet (default 384, at most 86% of
/// the screen) or the fixed height of a top / bottom one (default: fits the
/// content). [snapPoints] are fractions of the screen extent the panel can
/// rest at; it opens at [initialSnap].
Future<T?> showRubberSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  RubberSide side = RubberSide.right,
  double? size,
  RubberColor? color,
  bool barrierDismissible = true,
  bool enableDrag = true,
  List<double>? snapPoints,
  int initialSnap = 0,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  return navigator.push<T>(
    RubberSheetRoute<T>(
      builder: builder,
      side: side,
      size: size,
      color: color,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      scrimColor: RubberTheme.of(context).barrierColor,
      barrierDismissible: barrierDismissible,
      enableDrag: enableDrag,
      snapPoints: snapPoints,
      initialSnap: initialSnap,
      settings: routeSettings,
    ),
  );
}

/// The popup route used by [showRubberSheet]: a rubber panel attached to one
/// edge of the screen, driven by springs and drags.
///
/// The route paints its own blurred scrim (so it can thin out while the
/// panel is dragged away) and wraps whatever [builder] returns in the rubber
/// panel, so [builder] only provides the content (usually a [RubberSheet]).
class RubberSheetRoute<T> extends PopupRoute<T> {
  RubberSheetRoute({
    required this.builder,
    this.side = RubberSide.right,
    this.size,
    this.color,
    this.themes,
    this.scrimColor = const Color(0x80000000),
    this.barrierDismissible = true,
    this.barrierLabel = 'Dismiss',
    this.enableDrag = true,
    this.snapPoints,
    this.initialSnap = 0,
    this.semanticLabel = 'Sheet',
    super.settings,
  }) : assert(snapPoints == null || snapPoints.isNotEmpty),
       assert(
         snapPoints == null ||
             (initialSnap >= 0 && initialSnap < snapPoints.length),
       );

  /// Builds the content of the panel.
  final WidgetBuilder builder;

  /// The edge the panel is attached to.
  final RubberSide side;

  /// Width of a left / right panel, height of a top / bottom one.
  final double? size;

  /// Rubber of the panel. Defaults to the theme's surface.
  final RubberColor? color;

  /// Themes captured from the context that opened the sheet.
  final CapturedThemes? themes;

  /// Color of the scrim at full strength.
  final Color scrimColor;

  @override
  final bool barrierDismissible;

  @override
  final String? barrierLabel;

  /// Whether the panel can be dragged (to dismiss it or move between
  /// [snapPoints]).
  final bool enableDrag;

  /// Fractions (0..1] of the screen extent along the slide direction where
  /// the panel can rest. The largest one sets the panel's size.
  final List<double>? snapPoints;

  /// Index into [snapPoints] the panel opens at.
  final int initialSnap;

  /// Announced by screen readers when the panel opens.
  final String semanticLabel;

  Curve _exitCurve = Curves.easeInBack;

  @override
  Color? get barrierColor => null; // Painted by the panel frame instead.

  @override
  Duration get transitionDuration => const Duration(milliseconds: 520);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 320);

  /// Makes the next pop slide out at a speed matching a drag release.
  void _prepareDragExit(double velocity, double distance) {
    final c = controller;
    if (c == null) return;
    if (velocity > 250) {
      _exitCurve = Curves.easeOutCubic;
      final ms = (distance / math.max(velocity, 500) * 1000 * 1.7).clamp(
        110.0,
        320.0,
      );
      c.reverseDuration = Duration(milliseconds: ms.round());
    } else {
      _exitCurve = Curves.easeInCubic;
      c.reverseDuration = const Duration(milliseconds: 240);
    }
  }

  void _resetExit() {
    _exitCurve = Curves.easeInBack;
    controller?.reverseDuration = reverseTransitionDuration;
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = Builder(builder: builder);
    return themes?.wrap(page) ?? page;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final frame = _SheetFrame(route: this, animation: animation, child: child);
    return themes?.wrap(frame) ?? frame;
  }
}

/// Lets the content of a sheet know which edge it is attached to and how
/// far the rubber is stretched.
class _SheetScope extends InheritedWidget {
  const _SheetScope({
    required this.side,
    required this.stretch,
    required super.child,
  });

  final RubberSide side;
  final ValueListenable<double> stretch;

  static _SheetScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_SheetScope>();

  @override
  bool updateShouldNotify(_SheetScope oldWidget) =>
      oldWidget.side != side || oldWidget.stretch != stretch;
}

class _SheetFrame extends StatefulWidget {
  const _SheetFrame({
    required this.route,
    required this.animation,
    required this.child,
  });

  final RubberSheetRoute<dynamic> route;
  final Animation<double> animation;
  final Widget child;

  @override
  State<_SheetFrame> createState() => _SheetFrameState();
}

class _SheetFrameState extends State<_SheetFrame>
    with SingleTickerProviderStateMixin {
  /// Rubber hidden behind the screen edge, so the panel can stretch and
  /// overshoot without showing a gap.
  static const double _bleed = 48;

  /// Extra travel so the shadow / glow leaves the screen too.
  static const double _shadow = 30;

  /// Maximum rubber-band stretch in pixels.
  static const double _rubber = 110;

  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 240,
    ratio: 0.56,
  );

  /// Fraction of the panel hidden behind its edge: 1 = off screen, 0 = fully
  /// open, negative = stretched further into the screen.
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: 1,
  )..addListener(_onPos);
  final ValueNotifier<double> _stretch = ValueNotifier<double>(0);
  final RubberController _body = RubberController();
  final GlobalKey _panelKey = GlobalKey();

  bool _started = false;
  bool _reduceMotion = false;
  double? _exitFrom;
  bool _dragging = false;
  double _dragRaw = 0;
  double _prev = 1;
  double _target = 0;
  double _extent = 0;
  Size _screen = Size.zero;

  RubberSheetRoute<dynamic> get _route => widget.route;
  RubberSide get _side => _route.side;
  bool get _vertical => _side == RubberSide.top || _side == RubberSide.bottom;

  /// +1 when "toward the edge" is the positive axis direction.
  double get _outward =>
      _side == RubberSide.right || _side == RubberSide.bottom ? 1 : -1;

  /// Rest positions (in [_pos] units), one per snap point.
  List<double> get _rests {
    final snaps = _route.snapPoints;
    if (snaps == null) return const <double>[0];
    final top = snaps.reduce(math.max);
    return [for (final s in snaps) ((top - s) / top).clamp(0.0, 1.0)];
  }

  double get _extentOr {
    if (_extent > 1) return _extent;
    return _vertical ? math.max(200.0, _screen.height * 0.5) : 384;
  }

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
    widget.animation.addListener(_syncStretch);
  }

  @override
  void didUpdateWidget(_SheetFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      oldWidget.animation.removeStatusListener(_onStatus);
      oldWidget.animation.removeListener(_syncStretch);
      widget.animation.addStatusListener(_onStatus);
      widget.animation.addListener(_syncStretch);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _screen = MediaQuery.sizeOf(context);
    if (!_started) {
      _started = true;
      final rests = _rests;
      final rest = rests[_route.initialSnap.clamp(0, rests.length - 1)];
      _target = rest;
      if (_reduceMotion ||
          widget.animation.status == AnimationStatus.completed) {
        _pos.value = rest;
      } else {
        _pos.animateWith(
          SpringSimulation(_spring, 1, rest, 0, snapToEnd: true),
        );
      }
    }
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    widget.animation.removeListener(_syncStretch);
    _pos.dispose();
    _stretch.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.reverse) {
      if (_exitFrom == null) {
        _pos.stop();
        _dragging = false;
        _exitFrom = _pos.value;
      }
    } else if (status == AnimationStatus.forward && _exitFrom != null) {
      _exitFrom = null;
      _springTo(_target, 0);
    }
  }

  /// Current position, following the route's exit animation once it closes.
  double get _effectivePos {
    final from = _exitFrom;
    if (from == null) return _pos.value;
    final t = (1 - widget.animation.value).clamp(0.0, 1.0);
    final curve = _reduceMotion ? Curves.linear : _route._exitCurve;
    return from + (1 - from) * curve.transform(t);
  }

  double _stretchFor(double p) =>
      p < 0 ? math.min(-p * _extentOr, _rubber) : 0.0;

  void _syncStretch() {
    if (!mounted) return;
    _stretch.value = _stretchFor(_effectivePos);
  }

  void _onPos() {
    _syncStretch();
    final p = _pos.value;
    // The panel just arrived (or sprang back): its leading edge bulges.
    if (!_dragging &&
        _exitFrom == null &&
        _prev > _target + 0.002 &&
        p <= _target &&
        _pos.velocity < -0.5) {
      _bulge((-_pos.velocity * 0.2).clamp(0.35, 1.4));
    }
    _prev = p;
  }

  void _bulge(double strength) {
    final box = _panelKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final s = box.size;
    final at = switch (_side) {
      RubberSide.right => Offset(0, s.height / 2),
      RubberSide.left => Offset(s.width, s.height / 2),
      RubberSide.bottom => Offset(s.width / 2, 0),
      RubberSide.top => Offset(s.width / 2, s.height),
    };
    _body.poke(at, -strength);
  }

  void _springTo(double target, double velocity) {
    _target = target;
    if (_reduceMotion) {
      _pos.value = target;
      return;
    }
    _pos.animateWith(
      SpringSimulation(_spring, _pos.value, target, velocity, snapToEnd: true),
    );
  }

  double _rubberBand(double x) => _rubber * (1 - 1 / (x * 0.55 / _rubber + 1));

  double _rubberInverse(double y) {
    final r = (y / _rubber).clamp(0.0, 0.95);
    return _rubber / 0.55 * (1 / (1 - r) - 1);
  }

  void _onDragStart(DragStartDetails details) {
    if (!_route.enableDrag || _exitFrom != null) return;
    _dragging = true;
    _pos.stop();
    final p = _pos.value;
    _dragRaw = p >= 0 ? p * _extentOr : -_rubberInverse(-p * _extentOr);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    _dragRaw += (_vertical ? details.delta.dy : details.delta.dx) * _outward;
    final px = _dragRaw >= 0 ? _dragRaw : -_rubberBand(-_dragRaw);
    _pos.value = px / _extentOr;
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    _dragging = false;
    final e = _extentOr;
    final pps = details.velocity.pixelsPerSecond;
    final v = (_vertical ? pps.dy : pps.dx) * _outward; // px/s toward the edge
    final p = _pos.value;
    final rests = _rests;
    final lowest = rests.reduce(math.max);
    final projected = p + v / e * 0.16;
    final flick = v > 700 && p > lowest - 0.08;
    if (flick || projected > lowest + (1 - lowest) * 0.42) {
      _dismiss(v, e);
      return;
    }
    final aim = projected.clamp(0.0, lowest);
    var target = rests.first;
    for (final r in rests) {
      if ((r - aim).abs() < (target - aim).abs()) target = r;
    }
    _springTo(target, v / e);
  }

  Future<void> _dismiss(double velocity, double extent) async {
    _route._prepareDragExit(
      velocity,
      (1 - _pos.value).clamp(0.0, 1.0) * (extent + _shadow),
    );
    final popped = await Navigator.of(context).maybePop();
    if (!popped && mounted) {
      _route._resetExit();
      _springTo(_target, 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final route = _route;
    final side = _side;
    final vertical = _vertical;
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final snaps = route.snapPoints;
    final mainScreen = vertical ? screen.height : screen.width;
    final double? forced = snaps == null
        ? null
        : snaps.reduce(math.max).clamp(0.05, 1.0) * mainScreen;

    // The content keeps clear of system insets on the edges it touches.
    final insets = switch (side) {
      RubberSide.right => EdgeInsets.only(
        top: safe.top,
        bottom: safe.bottom,
        right: safe.right,
      ),
      RubberSide.left => EdgeInsets.only(
        top: safe.top,
        bottom: safe.bottom,
        left: safe.left,
      ),
      RubberSide.bottom => EdgeInsets.only(
        left: safe.left,
        right: safe.right,
        bottom: safe.bottom,
      ),
      RubberSide.top => EdgeInsets.only(
        left: safe.left,
        right: safe.right,
        top: safe.top,
      ),
    };
    Widget content = _SheetScope(
      side: side,
      stretch: _stretch,
      child: MediaQuery.removePadding(
        context: context,
        removeLeft: true,
        removeTop: true,
        removeRight: true,
        removeBottom: true,
        child: Padding(padding: insets, child: widget.child),
      ),
    );
    if (vertical) {
      final fixed = forced ?? route.size;
      content = fixed != null
          ? SizedBox(height: math.min(fixed, screen.height), child: content)
          : ConstrainedBox(
              constraints: BoxConstraints(maxHeight: screen.height * 0.88),
              child: content,
            );
    } else {
      content = SizedBox(
        width: forced ?? math.min(route.size ?? 384, screen.width * 0.86),
        child: content,
      );
    }
    content = _ExtentReporter(
      vertical: vertical,
      onExtent: (v) => _extent = v,
      child: content,
    );

    final drag = route.enableDrag;
    final color = route.color ?? theme.surface;

    final frame = AnimatedBuilder(
      animation: Listenable.merge([_pos, widget.animation]),
      child: content,
      builder: (context, content) {
        final p = _effectivePos;
        final stretch = _stretchFor(p);
        final spacer = vertical
            ? SizedBox(height: _bleed + stretch)
            : SizedBox(width: _bleed + stretch);
        final outerFirst = side == RubberSide.left || side == RubberSide.top;
        Widget panel = RubberBody(
          key: _panelKey,
          controller: _body,
          color: color,
          borderRadius: theme.radius + 10,
          elevation: 2,
          squishiness: 0.6,
          child: DefaultTextStyle.merge(
            style: theme.textStyle.copyWith(color: color.on),
            child: Flex(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: outerFirst ? [spacer, content!] : [content!, spacer],
            ),
          ),
        );
        panel = GestureDetector(
          onHorizontalDragStart: drag && !vertical ? _onDragStart : null,
          onHorizontalDragUpdate: drag && !vertical ? _onDragUpdate : null,
          onHorizontalDragEnd: drag && !vertical ? _onDragEnd : null,
          onVerticalDragStart: drag && vertical ? _onDragStart : null,
          onVerticalDragUpdate: drag && vertical ? _onDragUpdate : null,
          onVerticalDragEnd: drag && vertical ? _onDragEnd : null,
          child: panel,
        );

        final shown = (1 - p).clamp(0.0, 1.0);
        Widget scrim = ColoredBox(
          color: route.scrimColor.withValues(alpha: route.scrimColor.a * shown),
        );
        if (!_reduceMotion && shown > 0.02) {
          scrim = BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 4 * shown, sigmaY: 4 * shown),
            child: scrim,
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(child: scrim),
            CustomSingleChildLayout(
              delegate: _SheetLayout(
                side: side,
                hidden: math.max(0, p),
                bleed: _bleed,
                stretch: stretch,
                shadow: _shadow,
              ),
              child: panel,
            ),
          ],
        );
      },
    );

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: route.semanticLabel,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).maybePop(),
        },
        child: FocusScope(autofocus: true, child: frame),
      ),
    );
  }
}

/// Places the panel against its edge, [hidden] (0..1) of the way out.
class _SheetLayout extends SingleChildLayoutDelegate {
  _SheetLayout({
    required this.side,
    required this.hidden,
    required this.bleed,
    required this.stretch,
    required this.shadow,
  });

  final RubberSide side;
  final double hidden;
  final double bleed;
  final double stretch;
  final double shadow;

  bool get _vertical => side == RubberSide.top || side == RubberSide.bottom;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final s = constraints.biggest;
    return _vertical
        ? BoxConstraints(
            minWidth: s.width,
            maxWidth: s.width,
            maxHeight: s.height + bleed + stretch,
          )
        : BoxConstraints(
            minHeight: s.height,
            maxHeight: s.height,
            maxWidth: s.width + bleed + stretch,
          );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final visible = (_vertical ? childSize.height : childSize.width) - bleed;
    final travel = hidden * (visible - stretch + shadow);
    return switch (side) {
      RubberSide.right => Offset(size.width - visible + travel, 0),
      RubberSide.left => Offset(-bleed - travel, 0),
      RubberSide.bottom => Offset(0, size.height - visible + travel),
      RubberSide.top => Offset(0, -bleed - travel),
    };
  }

  @override
  bool shouldRelayout(_SheetLayout oldDelegate) =>
      oldDelegate.side != side ||
      oldDelegate.hidden != hidden ||
      oldDelegate.bleed != bleed ||
      oldDelegate.stretch != stretch ||
      oldDelegate.shadow != shadow;
}

/// Reports the laid-out extent of its child along the slide axis.
class _ExtentReporter extends SingleChildRenderObjectWidget {
  const _ExtentReporter({
    required this.vertical,
    required this.onExtent,
    super.child,
  });

  final bool vertical;
  final ValueChanged<double> onExtent;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderExtentReporter(vertical, onExtent);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderExtentReporter renderObject,
  ) {
    renderObject
      ..vertical = vertical
      ..onExtent = onExtent;
  }
}

class _RenderExtentReporter extends RenderProxyBox {
  _RenderExtentReporter(this.vertical, this.onExtent);

  bool vertical;
  ValueChanged<double> onExtent;

  @override
  void performLayout() {
    super.performLayout();
    onExtent(vertical ? size.height : size.width);
  }
}

/// The content of a sheet: a header ([title], [description]), a scrollable
/// body ([child]) and footer [actions], with a close (x) button. Show it with
/// [showRubberSheet].
///
/// In a left / right sheet the footer sits at the bottom of the screen; in a
/// top / bottom sheet the content sets the height.
class RubberSheet extends StatelessWidget {
  const RubberSheet({
    super.key,
    this.title,
    this.description,
    this.child,
    this.actions = const <Widget>[],
    this.showCloseButton = true,
    this.closeLabel = 'Close',
    this.padding = const EdgeInsets.all(24),
  });

  final Widget? title;
  final Widget? description;

  /// The body. It scrolls when it does not fit.
  final Widget? child;

  /// Footer buttons, aligned to the end.
  final List<Widget> actions;
  final bool showCloseButton;

  /// Accessibility label of the close button.
  final String closeLabel;
  final EdgeInsets padding;

  /// The edge the enclosing sheet is attached to (null outside a sheet).
  static RubberSide? sideOf(BuildContext context) =>
      _SheetScope.maybeOf(context)?.side;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final side = sideOf(context) ?? RubberSide.right;
    final vertical = side == RubberSide.top || side == RubberSide.bottom;
    final on = DefaultTextStyle.of(context).style.color ?? theme.foreground;
    final hasHeader = title != null || description != null;
    final closeGap = showCloseButton ? 38.0 : 0.0;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left,
        padding.top,
        padding.right + closeGap,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            DefaultTextStyle.merge(
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
              child: title!,
            ),
          if (description != null) ...[
            if (title != null) const SizedBox(height: 6),
            DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: on.withValues(alpha: 0.72),
              ),
              child: description!,
            ),
          ],
        ],
      ),
    );

    final body = child == null
        ? null
        : SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              padding.left,
              hasHeader ? 20 : 0,
              padding.right,
              4,
            ),
            child: RubberContentLayer(child: child),
          );

    final footer = actions.isEmpty
        ? SizedBox(height: padding.bottom)
        : Padding(
            padding: EdgeInsets.fromLTRB(
              padding.left,
              18,
              padding.right,
              padding.bottom,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: actions,
            ),
          );

    final column = Column(
      mainAxisSize: vertical ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasHeader)
          header
        else
          SizedBox(height: showCloseButton ? padding.top + 28 : padding.top),
        if (body != null)
          vertical ? Flexible(child: body) : Expanded(child: body)
        else if (!vertical)
          const Spacer(),
        footer,
      ],
    );

    return Stack(
      children: [
        column,
        if (showCloseButton)
          Positioned(
            top: 12,
            right: 12,
            child: RubberButton.icon(
              variant: RubberButtonVariant.ghost,
              icon: const RubberIcon(RubberIcons.close, size: 16),
              semanticLabel: closeLabel,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
      ],
    );
  }
}

/// A grab handle for sheets and drawers: a little groove that stretches
/// wider while the rubber is pulled.
class RubberSheetHandle extends StatelessWidget {
  const RubberSheetHandle({
    super.key,
    this.width = 46,
    this.padding = const EdgeInsets.only(top: 12, bottom: 4),
  });

  final double width;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final on = DefaultTextStyle.of(context).style.color ?? theme.foreground;
    final stretch = _SheetScope.maybeOf(context)?.stretch;

    Widget groove(double s) {
      final w = width + math.min(s, _SheetFrameState._rubber) * 0.5;
      final h = (6 - s * 0.015).clamp(4.0, 6.0);
      return Center(
        child: SizedBox(
          width: w,
          height: h,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(h),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [on.withValues(alpha: 0.3), on.withValues(alpha: 0.16)],
              ),
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: Padding(
        padding: padding,
        child: stretch == null
            ? groove(0)
            : ValueListenableBuilder<double>(
                valueListenable: stretch,
                builder: (context, s, _) => groove(s),
              ),
      ),
    );
  }
}
