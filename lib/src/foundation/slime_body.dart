import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'slime_color.dart';
import 'slime_painter.dart';
import 'slime_physics.dart';
import 'slime_surface.dart';
import 'slime_theme.dart';

/// What a [SlimeBody] does when it first appears.
enum SlimeEntrance {
  none,

  /// Stretch tall, land, squash and wobble.
  splat,

  /// A quick wobble of the outline.
  jiggle,
}

/// Lets a parent trigger physics on a [SlimeBody].
class SlimeController {
  _SlimeBodyState? _state;

  bool get isAttached => _state != null;

  void jiggle([double strength = 1]) => _state?._sim.jiggle(strength);
  void splat([double strength = 1]) => _state?._sim.splat(strength);
  void poke(Offset localPosition, [double strength = 1]) => _state?._sim.poke(localPosition, strength);
}

/// The building block of Slime UI: a wobbly, glossy rubber surface.
///
/// It sizes itself to [child] (plus [padding]), paints the holographic
/// rubber behind it, and runs a soft-body simulation that reacts to hover
/// (the edge leans toward the cursor and the sheen shifts), press (squash),
/// drag (the edge stretches after the pointer and snaps back) and layout
/// changes (edges trail behind and wobble into place).
class SlimeBody extends StatefulWidget {
  const SlimeBody({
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
    this.entrance = SlimeEntrance.none,
    this.entranceDelay = Duration.zero,
    this.inset = false,
    this.surfaceOpacity = 1,
  });

  final Widget? child;

  /// Rubber material. Defaults to the theme's surface.
  final SlimeColor? color;

  /// Corner radius. Defaults to the theme radius. Ignored when [circle].
  final double? borderRadius;

  /// Make a circle/capsule (radius = half of the shortest side).
  final bool circle;
  final EdgeInsetsGeometry? padding;
  final SlimeController? controller;

  /// Whether hover / press / drag deform the surface.
  final bool interactive;

  /// Multiplier for every physical effect.
  final double squishiness;

  /// Overrides the theme's spring constants.
  final SlimeWobble? wobble;

  /// Pattern inside the rubber. Overrides the theme's texture.
  final SlimeTexture? texture;

  /// Glossy, satin or matte. Overrides the theme's finish.
  final SlimeFinish? finish;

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

  final SlimeEntrance entrance;
  final Duration entranceDelay;

  /// Paint a recessed well (text fields, tracks, slots) instead of raised
  /// rubber. The outline still wobbles.
  final bool inset;

  /// Fades the painted surface without fading [child] (0 = invisible). Use
  /// it for ghost buttons and hover highlights.
  final double surfaceOpacity;

  @override
  State<SlimeBody> createState() => _SlimeBodyState();
}

class _SlimeBodyState extends State<SlimeBody> with SingleTickerProviderStateMixin {
  static int _seedCounter = 1;

  late final SlimeSim _sim;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _alive = false;
  Timer? _entranceTimer;
  int? _pointerId;

  @override
  void initState() {
    super.initState();
    _sim = SlimeSim(seed: _seedCounter++ * 7919)..onWake = _wake;
    _ticker = createTicker(_tick);
    widget.controller?._state = this;
    if (widget.entrance != SlimeEntrance.none) {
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
      case SlimeEntrance.splat:
        _sim.splat();
      case SlimeEntrance.jiggle:
        _sim.jiggle(0.8);
      case SlimeEntrance.none:
        break;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncConfig();
  }

  @override
  void didUpdateWidget(SlimeBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) oldWidget.controller?._state = null;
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
    final theme = SlimeTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _sim.wobble = widget.wobble ?? theme.wobble;
    _sim.squishiness = widget.squishiness;
    _alive = !reduceMotion && (widget.alive ?? theme.alive);
    _sim.ambient = _alive ? _sim.wobble.idle : 0;
    if (_alive) _wake();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final moving = _sim.step(dt);
    if (!moving && !_alive) {
      _ticker.stop();
      _last = Duration.zero;
    }
  }

  void _wake() {
    if (!mounted || _ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  @override
  void dispose() {
    _entranceTimer?.cancel();
    if (widget.controller?._state == this) widget.controller?._state = null;
    _ticker.dispose();
    _sim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final color = theme.resolve(widget.color ?? theme.surface);
    final radius = widget.circle ? double.infinity : (widget.borderRadius ?? theme.radius);
    final texture = widget.texture ?? theme.texture;
    final finish = widget.finish ?? theme.finish;

    Widget content = widget.child ?? const SizedBox.shrink();
    if (widget.padding != null) content = Padding(padding: widget.padding!, child: content);
    content = IconTheme.merge(
      data: IconThemeData(color: color.on),
      child: DefaultTextStyle.merge(style: TextStyle(color: color.on), child: content),
    );
    content = RepaintBoundary(child: content);
    if (widget.clipChild) content = ClipPath(clipper: SlimeClipper(_sim), child: content);

    Widget body = CustomPaint(
      painter: SlimePainter(
        sim: _sim,
        color: color,
        layer: SlimeLayer.back,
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
      ),
      foregroundPainter: SlimePainter(
        sim: _sim,
        color: color,
        layer: SlimeLayer.front,
        glow: theme.glow,
        texture: texture,
        finish: finish,
        alive: _alive,
        overlay: widget.clipChild,
        inset: widget.inset,
        surfaceOpacity: widget.surfaceOpacity,
      ),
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

    return RepaintBoundary(child: _SlimeLayout(sim: _sim, radius: radius, child: body));
  }
}

/// Reports the laid-out size to the simulation.
class _SlimeLayout extends SingleChildRenderObjectWidget {
  const _SlimeLayout({required this.sim, required this.radius, super.child});

  final SlimeSim sim;
  final double radius;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSlimeLayout(sim, radius);

  @override
  void updateRenderObject(BuildContext context, _RenderSlimeLayout renderObject) {
    renderObject
      ..sim = sim
      ..radius = radius;
  }
}

class _RenderSlimeLayout extends RenderProxyBox {
  _RenderSlimeLayout(this._sim, this._radius);

  SlimeSim _sim;
  set sim(SlimeSim value) {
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

  @override
  void performLayout() {
    super.performLayout();
    _sim.layout(size, _radius);
  }
}

/// Applies the squash & stretch scale around the centre without rebuilding.
class _SquashBox extends SingleChildRenderObjectWidget {
  const _SquashBox({required this.sim, super.child});

  final SlimeSim sim;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSquash(sim);

  @override
  void updateRenderObject(BuildContext context, _RenderSquash renderObject) => renderObject.sim = sim;
}

class _RenderSquash extends RenderProxyBox {
  _RenderSquash(this._sim);

  SlimeSim _sim;
  set sim(SlimeSim value) {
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
    if ((_sim.scaleX - _sx).abs() > 1e-4 || (_sim.scaleY - _sy).abs() > 1e-4) markNeedsPaint();
  }

  Matrix4 get _matrix {
    final cx = size.width / 2, cy = size.height / 2;
    return Matrix4.diagonal3Values(_sx, _sy, 1)..setTranslationRaw(cx - _sx * cx, cy - _sy * cy, 0);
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
class SlimePressable extends StatefulWidget {
  const SlimePressable({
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
  final SlimeColor? color;
  final EdgeInsetsGeometry padding;
  final double? borderRadius;
  final bool circle;
  final FocusNode? focusNode;
  final bool autofocus;
  final SlimeTexture? texture;
  final SlimeFinish? finish;
  final double elevation;
  final double squishiness;
  final String? semanticLabel;

  @override
  State<SlimePressable> createState() => _SlimePressableState();
}

class _SlimePressableState extends State<SlimePressable> {
  final SlimeController _controller = SlimeController();
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  void _activate() {
    if (!_enabled) return;
    _controller.jiggle(0.9);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _activate();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? widget.onPressed : null,
          child: Opacity(
            opacity: _enabled ? 1 : 0.5,
            child: SlimeBody(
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
                style: const TextStyle(fontWeight: FontWeight.w600, height: 1.2),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
