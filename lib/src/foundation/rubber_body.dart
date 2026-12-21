import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'rubber_clock.dart';
import 'rubber_color.dart';
import 'rubber_layer.dart';
import 'rubber_fade.dart';
import 'rubber_painter.dart';
import 'rubber_physics.dart';
import 'rubber_skin.dart';
import 'rubber_surface.dart';
import 'rubber_theme.dart';

/// What a [RubberBody] does when it first appears.
enum RubberEntrance {
  none,

  /// Stretch tall, land, squash and wobble.
  splat,

  /// A quick wobble of the outline.
  jiggle,
}

/// Lets a parent trigger physics on a [RubberBody].
class RubberController {
  _RubberBodyState? _state;

  bool get isAttached => _state != null;

  void jiggle([double strength = 1]) => _state?._sim.jiggle(strength);
  void splat([double strength = 1]) => _state?._sim.splat(strength);
  void poke(Offset localPosition, [double strength = 1]) =>
      _state?._sim.poke(localPosition, strength);
}

/// The building block of Rubber UI: a wobbly, glossy rubber surface.
///
/// It sizes itself to [child] (plus [padding]), paints the holographic
/// rubber behind it, and runs a soft-body simulation that reacts to hover
/// (the edge leans toward the cursor and the sheen shifts), press (squash),
/// drag (the edge stretches after the pointer and snaps back) and layout
/// changes (edges trail behind and wobble into place).
class RubberBody extends StatefulWidget {
  const RubberBody({
    super.key,
    this.child,
    this.color,
    this.borderRadius,
    this.circle = false,
    this.padding,
    this.controller,
    this.interactive = true,
    this.squishiness = 1,
    this.wobble,
    this.texture,
    this.finish,
    this.alive,
    this.focused = false,
    this.clipChild = false,
    this.elevation = 1,
    this.ringColor,
    this.ringWidth = 0,
    this.entrance = RubberEntrance.none,
    this.entranceDelay = Duration.zero,
    this.inset = false,
    this.surfaceOpacity = 1,
  });

  final Widget? child;

  /// Rubber material. Defaults to the theme's surface.
  final RubberColor? color;

  /// Corner radius. Defaults to the theme radius. Ignored when [circle].
  final double? borderRadius;

  /// Make a circle/capsule (radius = half of the shortest side).
  final bool circle;
  final EdgeInsetsGeometry? padding;
  final RubberController? controller;

  /// Whether hover / press / drag deform the surface.
  final bool interactive;

  /// Multiplier for every physical effect.
  final double squishiness;

  /// Overrides the theme's spring constants.
  final RubberWobble? wobble;

  /// Pattern inside the rubber. Overrides the theme's texture.
  final RubberTexture? texture;

  /// Glossy, satin or matte. Overrides the theme's finish.
  final RubberFinish? finish;

  /// Overrides the theme's ambient animation setting.
  final bool? alive;

  /// Draw a focus glow around the surface.
  final bool focused;

  /// Clip the child to the deforming outline and draw the glossy finish
  /// over it (use for images).
  final bool clipChild;

  /// Shadow / glow strength (0 = flat).
  final double elevation;

  /// Optional solid ring around the outline (e.g. to separate stacked avatars).
  final Color? ringColor;
  final double ringWidth;

  final RubberEntrance entrance;
  final Duration entranceDelay;

  /// Paint a recessed well (text fields, tracks, slots) instead of raised
  /// rubber. The outline still wobbles.
  final bool inset;

  /// Fades the painted surface without fading [child] (0 = invisible). Use
  /// it for ghost buttons and hover highlights.
  final double surfaceOpacity;

  @override
  State<RubberBody> createState() => _RubberBodyState();
}

class _RubberBodyState extends State<RubberBody>
    with SingleTickerProviderStateMixin
    implements RubberIdler {
  static int _seedCounter = 1;

  late final RubberSim _sim;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _alive = false;
  bool _tickersEnabled = true;
  Timer? _entranceTimer;
  int? _pointerId;

  @override
  void initState() {
    super.initState();
    _sim = RubberSim(seed: _seedCounter++ * 7919)..onWake = _wake;
    _ticker = createTicker(_tick);
    widget.controller?._state = this;
    if (widget.entrance != RubberEntrance.none) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.entranceDelay == Duration.zero) {
          _runEntrance();
        } else {
          _entranceTimer = Timer(widget.entranceDelay, _runEntrance);
        }
      });
    }
  }

  void _runEntrance() {
    if (!mounted) return;
    switch (widget.entrance) {
      case RubberEntrance.splat:
        _sim.splat();
      case RubberEntrance.jiggle:
        _sim.jiggle(0.8);
      case RubberEntrance.none:
        break;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickersEnabled = TickerMode.valuesOf(context).enabled;
    _syncConfig();
  }

  @override
  void didUpdateWidget(RubberBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
    }
    if (!widget.interactive && oldWidget.interactive) {
      _sim.hover(null);
      _sim.pointerUp();
      _pointerId = null;
    }
    _syncConfig();
  }

  void _syncConfig() {
    final theme = RubberTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _sim.wobble = widget.wobble ?? theme.wobble;
    _sim.squishiness = widget.squishiness;
    _alive = !reduceMotion && (widget.alive ?? theme.alive);
    _sim.ambient = _alive ? _sim.wobble.idle : 0;
    _syncIdle();
  }

  // The springs run on this surface's own ticker, and only while something
  // moves. At rest, the shared clock takes over the idle wobble and twinkle.

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (_sim.step(dt)) return;
    _ticker.stop();
    _last = Duration.zero;
    _syncIdle();
  }

  void _wake() {
    if (!mounted || _ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
    _syncIdle();
  }

  /// Whether there is any rubber to see.
  bool get _visible => widget.surfaceOpacity > 0.002;

  void _syncIdle() {
    if (_alive && _visible && _tickersEnabled && !_ticker.isActive) {
      RubberClock.add(this);
    } else {
      RubberClock.remove(this);
    }
  }

  @override
  RenderObject? get idleRenderObject => context.findRenderObject();

  @override
  void idle(double dt) => _sim.idle(dt);

  @override
  void dispose() {
    _entranceTimer?.cancel();
    if (widget.controller?._state == this) widget.controller?._state = null;
    RubberClock.remove(this);
    _ticker.dispose();
    RubberSkins.release(_sim);
    _sim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = theme.resolve(widget.color ?? theme.surface);
    final radius = widget.circle
        ? double.infinity
        : (widget.borderRadius ?? theme.radius);
    final texture = widget.texture ?? theme.texture;
    final finish = widget.finish ?? theme.finish;

    Widget? content = widget.child;
    if (widget.padding != null) {
      content = Padding(padding: widget.padding!, child: content);
    }
    if (content != null) {
      content = IconTheme.merge(
        data: IconThemeData(color: color.on),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: color.on),
          child: content,
        ),
      );
      content = RubberContentLayer(enabled: _visible, child: content);
      if (widget.clipChild) {
        content = ClipPath(clipper: RubberClipper(_sim), child: content);
      }
    }

    // Glints shine over the content. Every layer costs time on every frame
    // though, so when the content stays clear of them they share the back one.
    final padding = widget.padding?.resolve(
      Directionality.maybeOf(context) ?? TextDirection.ltr,
    );
    final glintsBehind =
        !widget.clipChild &&
        (widget.child == null ||
            padding != null && math.max(padding.left, padding.top) >= 14);
    final glints = !widget.inset && finish != RubberFinish.matte;
    final front =
        !widget.inset && widget.clipChild || (glints && !glintsBehind);

    RubberPainter painter(RubberLayer layer) => RubberPainter(
      sim: _sim,
      color: color,
      layer: layer,
      glow: theme.glow,
      elevation: widget.elevation,
      texture: texture,
      finish: finish,
      alive: _alive,
      overlay: widget.clipChild,
      focus: widget.focused,
      focusColor: theme.focusRing,
      ringColor: widget.ringColor,
      ringWidth: widget.ringWidth,
      inset: widget.inset,
      surfaceOpacity: widget.surfaceOpacity,
      glintsBehind: glintsBehind,
      pixelRatio: MediaQuery.maybeDevicePixelRatioOf(context),
    );
    Widget body = CustomPaint(
      painter: _visible ? painter(RubberLayer.back) : null,
      foregroundPainter: _visible && front ? painter(RubberLayer.front) : null,
      child: content,
    );
    body = _SquashBox(sim: _sim, child: body);

    if (widget.interactive) {
      body = MouseRegion(
        onHover: (e) => _sim.hover(e.localPosition),
        onExit: (_) => _sim.hover(null),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            if (_pointerId != null) return;
            _pointerId = e.pointer;
            _sim.pointerDown(e.localPosition);
          },
          onPointerMove: (e) {
            if (e.pointer == _pointerId) _sim.pointerMove(e.localPosition);
          },
          onPointerUp: (e) {
            if (e.pointer != _pointerId) return;
            _pointerId = null;
            _sim.pointerUp();
          },
          onPointerCancel: (e) {
            if (e.pointer != _pointerId) return;
            _pointerId = null;
            _sim.pointerUp();
          },
          child: body,
        ),
      );
    }

    return _RubberLayout(
      sim: _sim,
      radius: radius,
      isolated: _visible,
      child: body,
    );
  }
}

/// Reports the laid-out size to the simulation, and keeps the surface's
/// repaints to itself.
class _RubberLayout extends SingleChildRenderObjectWidget {
  const _RubberLayout({
    required this.sim,
    required this.radius,
    required this.isolated,
    super.child,
  });

  final RubberSim sim;
  final double radius;

  /// Whether to paint into a layer of its own. An invisible surface never
  /// repaints, so it can do without.
  final bool isolated;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRubberLayout(sim, radius, isolated);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderRubberLayout renderObject,
  ) {
    renderObject
      ..sim = sim
      ..radius = radius
      ..isolated = isolated;
  }
}

class _RenderRubberLayout extends RenderProxyBox {
  _RenderRubberLayout(this._sim, this._radius, this._isolated);

  RubberSim _sim;
  set sim(RubberSim value) {
    if (value == _sim) return;
    _sim = value;
    markNeedsLayout();
  }

  double _radius;
  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsLayout();
  }

  bool _isolated;
  set isolated(bool value) {
    if (value == _isolated) return;
    _isolated = value;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  // Not without a child: a new render object must not start out as one, or it
  // couldn't change its mind before it is first painted.
  @override
  bool get isRepaintBoundary => child != null && _isolated;

  @override
  void performLayout() {
    super.performLayout();
    _sim.layout(size, _radius);
  }
}

/// Applies the squash & stretch scale around the centre without rebuilding.
class _SquashBox extends SingleChildRenderObjectWidget {
  const _SquashBox({required this.sim, super.child});

  final RubberSim sim;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSquash(sim);

  @override
  void updateRenderObject(BuildContext context, _RenderSquash renderObject) =>
      renderObject.sim = sim;
}

class _RenderSquash extends RenderProxyBox {
  _RenderSquash(this._sim);

  RubberSim _sim;
  set sim(RubberSim value) {
    if (value == _sim) return;
    if (attached) _sim.removeListener(_changed);
    _sim = value;
    if (attached) _sim.addListener(_changed);
    markNeedsPaint();
  }

  double _sx = 1, _sy = 1;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _sim.addListener(_changed);
  }

  @override
  void detach() {
    _sim.removeListener(_changed);
    super.detach();
  }

  void _changed() {
    if ((_sim.scaleX - _sx).abs() > 1e-4 || (_sim.scaleY - _sy).abs() > 1e-4) {
      markNeedsPaint();
    }
  }

  Matrix4 get _matrix {
    final cx = size.width / 2, cy = size.height / 2;
    return Matrix4.diagonal3Values(_sx, _sy, 1)
      ..setTranslationRaw(cx - _sx * cx, cy - _sy * cy, 0);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _sx = _sim.scaleX;
    _sy = _sim.scaleY;
    if ((_sx - 1).abs() < 1e-4 && (_sy - 1).abs() < 1e-4) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _matrix,
      super.paint,
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_matrix);
  }
}

/// A focusable, keyboard-activatable rubber surface that calls [onPressed].
///
/// The foundation for buttons and other pressables: squashes when pressed,
/// bounces back on release, jiggles on keyboard activation.
class RubberPressable extends StatefulWidget {
  const RubberPressable({
    super.key,
    required this.child,
    this.onPressed,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
    this.borderRadius,
    this.circle = false,
    this.focusNode,
    this.autofocus = false,
    this.texture,
    this.finish,
    this.elevation = 1,
    this.squishiness = 1,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final RubberColor? color;
  final EdgeInsetsGeometry padding;
  final double? borderRadius;
  final bool circle;
  final FocusNode? focusNode;
  final bool autofocus;
  final RubberTexture? texture;
  final RubberFinish? finish;
  final double elevation;
  final double squishiness;
  final String? semanticLabel;

  @override
  State<RubberPressable> createState() => _RubberPressableState();
}

class _RubberPressableState extends State<RubberPressable> {
  final RubberController _controller = RubberController();
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  void _activate() {
    if (!_enabled) return;
    _controller.jiggle(0.9);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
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
          onTap: _enabled ? widget.onPressed : null,
          child: RubberFade(
            opacity: _enabled ? 1 : 0.5,
            child: RubberBody(
              controller: _controller,
              color: widget.color ?? theme.primary,
              padding: widget.padding,
              borderRadius: widget.borderRadius,
              circle: widget.circle,
              texture: widget.texture,
              finish: widget.finish,
              elevation: widget.elevation,
              squishiness: widget.squishiness,
              interactive: _enabled,
              focused: _focused,
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
