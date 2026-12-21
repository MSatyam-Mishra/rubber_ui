import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Spring constants for the soft-body simulation behind every surface.
///
/// The outline of a surface is a ring of spring-mass nodes. Each node is
/// pulled back to rest by [stiffness], coupled to its neighbours by
/// [tension] (so a poke travels around the edge as a wave) and slowed by
/// [damping]. A separate spring drives the whole-body squash & stretch.
@immutable
class RubberWobble {
  const RubberWobble({
    this.stiffness = 230,
    this.damping = 4.4,
    this.tension = 1050,
    this.squashStiffness = 300,
    this.squashDamping = 6,
    this.stretch = 1.15,
    this.idle = 0.6,
  });

  final double stiffness;
  final double damping;
  final double tension;
  final double squashStiffness;
  final double squashDamping;

  /// Multiplier for how far the rubber stretches when pulled or poked.
  final double stretch;

  /// Amplitude (in logical pixels) of the gentle wobble a surface makes on
  /// its own while the theme is `alive`. 0 = perfectly still at rest.
  final double idle;

  /// Bouncy rubber: springy, lively wobble. The default.
  static const RubberWobble rubber = RubberWobble();

  /// Soft jelly: slower, bigger and longer-lasting wobble.
  static const RubberWobble jelly = RubberWobble(
    stiffness: 140,
    damping: 2.6,
    tension: 800,
    squashStiffness: 190,
    squashDamping: 3.6,
    stretch: 1.5,
    idle: 1.2,
  );

  /// Firm rubber: small, quickly settling wobble.
  static const RubberWobble firm = RubberWobble(
    stiffness: 480,
    damping: 13,
    tension: 1700,
    squashStiffness: 560,
    squashDamping: 19,
    stretch: 0.6,
    idle: 0,
  );

  RubberWobble copyWith({
    double? stiffness,
    double? damping,
    double? tension,
    double? squashStiffness,
    double? squashDamping,
    double? stretch,
    double? idle,
  }) {
    return RubberWobble(
      stiffness: stiffness ?? this.stiffness,
      damping: damping ?? this.damping,
      tension: tension ?? this.tension,
      squashStiffness: squashStiffness ?? this.squashStiffness,
      squashDamping: squashDamping ?? this.squashDamping,
      stretch: stretch ?? this.stretch,
      idle: idle ?? this.idle,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RubberWobble &&
      other.stiffness == stiffness &&
      other.damping == damping &&
      other.tension == tension &&
      other.squashStiffness == squashStiffness &&
      other.squashDamping == squashDamping &&
      other.stretch == stretch &&
      other.idle == idle;

  @override
  int get hashCode => Object.hash(
    stiffness,
    damping,
    tension,
    squashStiffness,
    squashDamping,
    stretch,
    idle,
  );
}

/// Points around an outline where the edge displacement is wanted, with the
/// idle waves' sines precomputed so that sampling needs no trigonometry.
class EdgeSampler {
  EdgeSampler(this.length)
    : _u = Float64List(length),
      _s2 = Float64List(length),
      _c2 = Float64List(length),
      _s3 = Float64List(length),
      _c3 = Float64List(length),
      displacement = Float64List(length);

  final int length;
  final Float64List _u, _s2, _c2, _s3, _c3;

  /// Outward displacement at every point (filled by [RubberSim.sampleEdge]).
  final Float64List displacement;

  /// Puts point [j] at perimeter fraction [u] (0..1).
  void place(int j, double u) {
    _u[j] = u;
    _s2[j] = math.sin(math.pi * 4 * u);
    _c2[j] = math.cos(math.pi * 4 * u);
    _s3[j] = math.sin(math.pi * 6 * u);
    _c3[j] = math.cos(math.pi * 6 * u);
  }
}

/// The soft-body simulation for one surface.
///
/// It owns the deformed outline (a rounded rectangle whose edge is driven by
/// a ring of springs), the whole-body squash spring, the hover "tilt" used by
/// the holographic sheen, and a cache for texture layouts. Painters listen to it.
class RubberSim extends ChangeNotifier {
  RubberSim({int seed = 0}) : _seed = seed, _random = math.Random(seed);

  final int _seed;
  final math.Random _random;

  /// Called whenever the simulation needs frames again (after a poke, a
  /// resize, pointer input...). The owner restarts its ticker here.
  VoidCallback? onWake;

  RubberWobble wobble = RubberWobble.rubber;

  /// Global multiplier for every interaction effect.
  double squishiness = 1;

  // ------------------------------------------------------------- geometry
  Size _size = Size.zero;
  double _radius = 0;
  double _perimeter = 0;

  Size get size => _size;
  double get radius => _radius;

  // nodes (physics resolution)
  int _n = 0;
  Float64List _d = Float64List(0);
  Float64List _v = Float64List(0);
  Float64List _acc = Float64List(0);
  Float64List _target = Float64List(0);
  Float64List _bx = Float64List(0);
  Float64List _by = Float64List(0);
  Float64List _nx = Float64List(0);
  Float64List _ny = Float64List(0);

  // render samples (outline resolution)
  int _m = 0;
  Float64List _sx = Float64List(0);
  Float64List _sy = Float64List(0);
  Float64List _snx = Float64List(0);
  Float64List _sny = Float64List(0);
  Float64List _px = Float64List(0);
  Float64List _py = Float64List(0);
  EdgeSampler _edge = EdgeSampler(0);
  int _glint = 0;

  final Float64List _scratch = Float64List(4);
  Path? _path;

  // ---------------------------------------------------------------- state
  double _time = 0;
  double _squash = 0;
  double _squashV = 0;
  double _squashTarget = 0;

  Offset? _hover;
  Offset? _pointer;
  bool _pressed = false;
  bool _snapped = false;

  Offset _tilt = Offset.zero;
  Offset _tiltV = Offset.zero;

  // Largest edge displacement right now, and a counter of visual changes.
  double _peak = 0;
  int _revision = 0;

  final Map<Object, Object> _memo = <Object, Object>{};
  double _memoArea = 0;

  /// Amplitude of the idle wobble (set by the owner; 0 when not alive).
  double get ambient => _ambient;
  double _ambient = 0;
  set ambient(double value) {
    if (value == _ambient) return;
    _ambient = value;
    _path = null;
    _revision++;
  }

  /// Seconds the simulation has been running (drives twinkle and sheen).
  double get time => _time;

  /// Smoothed pointer position across the surface in -1..1 (0 = centre).
  Offset get tilt => _tilt;

  /// Random seed of this surface (stable for its lifetime).
  int get seed => _seed;

  /// Caches a value (e.g. a texture's random layout) until the surface's
  /// area changes by more than 30%.
  T memo<T extends Object>(Object key, T Function() build) =>
      _memo.putIfAbsent(key, build) as T;

  bool get isPressed => _pressed;

  /// Goes up whenever the surface looks different (painters cache by it).
  int get revision => _revision;

  /// Whether the outline is within about a pixel of its rest shape, so that a
  /// painter can use [restShape] in place of the exact [outline].
  bool get isCalm => _peak + _idleAmplitude < 1.15;

  /// The undeformed outline.
  RRect get restShape =>
      RRect.fromRectAndRadius(Offset.zero & _size, Radius.circular(_radius));

  double get _idleAmplitude =>
      ambient * (_size.shortestSide / 60).clamp(0.6, 1.6) * squishiness;

  /// Horizontal / vertical scale produced by the squash spring.
  double get scaleX => _size.width <= 0 ? 1 : 1 + 0.55 * _squash / _size.width;
  double get scaleY => _size.height <= 0 ? 1 : 1 - _squash / _size.height;

  int get sampleCount => _m;

  /// Deformed outline point [j] (valid after reading [outline]).
  Offset samplePoint(int j) => Offset(_px[j], _py[j]);

  /// Rest-shape outward normal at sample [j].
  Offset sampleNormal(int j) => Offset(_snx[j], _sny[j]);

  /// The sample that faces the light (the top-left) most.
  int get glintSample => _glint;

  /// Where outline sample [j] is now, without building the whole [outline].
  Offset deformedSample(int j) {
    if (_path != null) return samplePoint(j);
    final d = _peak == 0 && ambient == 0 ? 0.0 : _displacement(j / _m);
    return Offset(_sx[j] + _snx[j] * d, _sy[j] + _sny[j] * d);
  }

  double get _maxIn => math.min(_size.shortestSide * 0.22, 14.0);
  double get _maxOut => math.max(
    _maxIn,
    math.min(_size.shortestSide * 0.5, 44.0) * wobble.stretch * squishiness,
  );

  // ------------------------------------------------------------- layout

  /// Called by the render tree whenever the surface is laid out.
  void layout(Size size, double radius) {
    if (size.width <= 0 || size.height <= 0) return;
    final r = radius.clamp(0.0, size.shortestSide / 2);
    if (size == _size && r == _radius) return;
    final old = _size;
    _size = size;
    _radius = r;
    _perimeter =
        2 * math.max(0.0, size.width - 2 * r) +
        2 * math.max(0.0, size.height - 2 * r) +
        2 * math.pi * r;

    final desired = (_perimeter / 14).round().clamp(14, 80);
    if (_n == 0) {
      _allocNodes(desired);
    } else if ((desired - _n).abs() > _n * 0.35) {
      _resampleNodes(desired);
    }
    for (var i = 0; i < _n; i++) {
      _pointAt(i / _n * _perimeter, _scratch);
      _bx[i] = _scratch[0];
      _by[i] = _scratch[1];
      _nx[i] = _scratch[2];
      _ny[i] = _scratch[3];
    }

    final m = (_perimeter / 3).round().clamp(40, 520);
    if (m != _m) {
      _m = m;
      _sx = Float64List(m);
      _sy = Float64List(m);
      _snx = Float64List(m);
      _sny = Float64List(m);
      _px = Float64List(m);
      _py = Float64List(m);
      _edge = EdgeSampler(m);
      for (var j = 0; j < m; j++) {
        _edge.place(j, j / m);
      }
    }
    var facing = -double.infinity;
    for (var j = 0; j < _m; j++) {
      _pointAt(j / _m * _perimeter, _scratch);
      _sx[j] = _scratch[0];
      _sy[j] = _scratch[1];
      _snx[j] = _scratch[2];
      _sny[j] = _scratch[3];
      final f = -_scratch[2] - _scratch[3];
      if (f > facing) {
        facing = f;
        _glint = j;
      }
    }

    final area = size.width * size.height;
    if ((area - _memoArea).abs() > _memoArea * 0.3) {
      _memo.clear();
      _memoArea = area;
    }

    _path = null;

    // Jelly lag: when the surface grows, its far edges trail behind the
    // layout and then spring after it.
    if (old.width > 0 && old.height > 0) {
      final dw = size.width - old.width;
      final dh = size.height - old.height;
      if (dw.abs() > 0.01 || dh.abs() > 0.01) {
        final lag = 0.5 * squishiness * wobble.stretch;
        final lo = -_maxIn, hi = _maxOut;
        for (var i = 0; i < _n; i++) {
          final push = math.max(0.0, _nx[i]) * dw + math.max(0.0, _ny[i]) * dh;
          _d[i] = (_d[i] - push * lag).clamp(lo, hi);
        }
        onWake?.call();
      }
    }
    _measurePeak();
    _revision++;
  }

  void _measurePeak() {
    var peak = 0.0;
    for (var i = 0; i < _n; i++) {
      final d = _d[i].abs();
      if (d > peak) peak = d;
    }
    _peak = peak;
  }

  void _allocNodes(int n) {
    _n = n;
    _d = Float64List(n);
    _v = Float64List(n);
    _acc = Float64List(n);
    _target = Float64List(n);
    _bx = Float64List(n);
    _by = Float64List(n);
    _nx = Float64List(n);
    _ny = Float64List(n);
  }

  void _resampleNodes(int n) {
    final oldD = _d, oldV = _v, oldN = _n;
    _allocNodes(n);
    for (var i = 0; i < n; i++) {
      final f = i / n * oldN;
      final a = f.floor() % oldN, b = (a + 1) % oldN, t = f - f.floor();
      _d[i] = oldD[a] + (oldD[b] - oldD[a]) * t;
      _v[i] = oldV[a] + (oldV[b] - oldV[a]) * t;
    }
  }

  /// Point + outward normal at arc length [s] around the rounded rectangle,
  /// starting at the left end of the top edge and going clockwise.
  void _pointAt(double s, Float64List o) {
    final w = _size.width, h = _size.height, r = _radius;
    final ew = math.max(0.0, w - 2 * r), eh = math.max(0.0, h - 2 * r);
    final q = math.pi * r / 2;
    s %= _perimeter;
    if (s < ew) {
      o[0] = r + s;
      o[1] = 0;
      o[2] = 0;
      o[3] = -1;
      return;
    }
    s -= ew;
    if (s < q) return _arc(w - r, r, -math.pi / 2 + s / r, o);
    s -= q;
    if (s < eh) {
      o[0] = w;
      o[1] = r + s;
      o[2] = 1;
      o[3] = 0;
      return;
    }
    s -= eh;
    if (s < q) return _arc(w - r, h - r, s / r, o);
    s -= q;
    if (s < ew) {
      o[0] = w - r - s;
      o[1] = h;
      o[2] = 0;
      o[3] = 1;
      return;
    }
    s -= ew;
    if (s < q) return _arc(r, h - r, math.pi / 2 + s / r, o);
    s -= q;
    if (s < eh) {
      o[0] = 0;
      o[1] = h - r - s;
      o[2] = -1;
      o[3] = 0;
      return;
    }
    s -= eh;
    _arc(r, r, math.pi + (r == 0 ? 0 : s / r), o);
  }

  void _arc(double cx, double cy, double a, Float64List o) {
    final c = math.cos(a), sn = math.sin(a);
    o[0] = cx + _radius * c;
    o[1] = cy + _radius * sn;
    o[2] = c;
    o[3] = sn;
  }

  /// Catmull-Rom interpolated edge displacement at perimeter fraction [u].
  double _dispAt(double u) {
    final n = _n;
    final f = u * n;
    final i = f.floor();
    final t = f - i;
    final p0 = _d[(i - 1) % n],
        p1 = _d[i % n],
        p2 = _d[(i + 1) % n],
        p3 = _d[(i + 2) % n];
    return 0.5 *
        (2 * p1 +
            (-p0 + p2) * t +
            (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t +
            (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t);
  }

  double get _phase => (_seed % 997) / 997 * math.pi * 2;

  /// Displacement at perimeter fraction [u], idle waves included.
  double _displacement(double u) {
    final d = _peak == 0 ? 0.0 : _dispAt(u);
    final amb = _idleAmplitude;
    if (amb <= 0) return d;
    final ph = _phase;
    return d +
        amb *
            (0.6 * math.sin(math.pi * 4 * u + _time * 1.9 + ph) +
                0.4 * math.sin(math.pi * 6 * u - _time * 1.3 + ph * 2));
  }

  /// Fills [EdgeSampler.displacement] with the current edge displacement:
  /// the springs plus the idle wobble (two slow waves travelling around the
  /// outline).
  void sampleEdge(EdgeSampler edge) {
    final out = edge.displacement;
    final count = edge.length;
    if (_peak == 0 || _n == 0) {
      out.fillRange(0, count, 0);
    } else {
      final u = edge._u;
      for (var j = 0; j < count; j++) {
        out[j] = _dispAt(u[j]);
      }
    }
    final amb = _idleAmplitude;
    if (amb <= 0) return;
    // sin(a + b) = sin a cos b + cos a sin b, with a fixed per point.
    final ph = _phase;
    final p2 = _time * 1.9 + ph, p3 = -_time * 1.3 + ph * 2;
    final a2 = 0.6 * amb * math.cos(p2), b2 = 0.6 * amb * math.sin(p2);
    final a3 = 0.4 * amb * math.cos(p3), b3 = 0.4 * amb * math.sin(p3);
    final s2 = edge._s2, c2 = edge._c2, s3 = edge._s3, c3 = edge._c3;
    for (var j = 0; j < count; j++) {
      out[j] += s2[j] * a2 + c2[j] * b2 + s3[j] * a3 + c3[j] * b3;
    }
  }

  /// The current deformed outline, in local coordinates.
  Path get outline {
    final cached = _path;
    if (cached != null) return cached;
    final p = Path();
    if (_m == 0 || _n == 0) {
      p.addRRect(
        RRect.fromRectAndRadius(Offset.zero & _size, Radius.circular(_radius)),
      );
      return _path = p;
    }
    sampleEdge(_edge);
    final d = _edge.displacement;
    final points = List<Offset>.generate(_m, (j) {
      final x = _px[j] = _sx[j] + _snx[j] * d[j];
      final y = _py[j] = _sy[j] + _sny[j] * d[j];
      return Offset(x, y);
    }, growable: false);
    p.addPolygon(points, true);
    return _path = p;
  }

  // ---------------------------------------------------------- interaction

  void hover(Offset? position) {
    if (_hover == position) return;
    final entering = _hover == null && position != null;
    final leaving = _hover != null && position == null;
    _hover = position;
    // A little wiggle when the cursor arrives or leaves.
    if (entering && !_pressed) {
      poke(position, -0.45);
      jiggle(0.22);
    } else if (leaving && !_pressed) {
      jiggle(0.15);
    }
    onWake?.call();
  }

  void pointerDown(Offset position) {
    _pressed = true;
    _snapped = false;
    _pointer = position;
    _squashTarget =
        math.min(_size.height * 0.08, 5.5) * squishiness * wobble.stretch;
    poke(position, 0.5);
  }

  void pointerMove(Offset position) {
    if (!_pressed) return;
    _pointer = position;
    if (!_snapped && _outsideDistance(position) > 110 * wobble.stretch) {
      // Stretched too far: the rubber snaps back on its own.
      _snapped = true;
      jiggle(0.9);
    }
    onWake?.call();
  }

  void pointerUp() {
    if (!_pressed) return;
    _pressed = false;
    _pointer = null;
    _squashTarget = 0;
    _squashV -= 45 * squishiness * wobble.stretch;
    jiggle(0.3);
  }

  double _outsideDistance(Offset p) {
    final dx = math.max(0.0, math.max(-p.dx, p.dx - _size.width));
    final dy = math.max(0.0, math.max(-p.dy, p.dy - _size.height));
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Random wobble of the whole outline (used on taps, toggles, keyboard activation).
  void jiggle([double strength = 1]) {
    if (_n == 0) return;
    final a = 60.0 * strength * squishiness * wobble.stretch;
    final ph1 = _random.nextDouble() * math.pi * 2;
    final ph2 = _random.nextDouble() * math.pi * 2;
    for (var i = 0; i < _n; i++) {
      final u = i / _n;
      _v[i] +=
          a *
          (0.65 * math.sin(math.pi * 4 * u + ph1) +
              0.35 * math.sin(math.pi * 6 * u + ph2));
    }
    _squashV +=
        _squashAmplitude * 0.6 * strength * math.sqrt(wobble.squashStiffness);
    onWake?.call();
  }

  /// A landing impact: stretch tall, then squash and wobble.
  void splat([double strength = 1]) {
    if (_n == 0) return;
    final amp = _squashAmplitude * strength;
    _squash = -amp * 0.7;
    _squashV = amp * math.sqrt(wobble.squashStiffness) * 1.4;
    final a = 70.0 * strength * squishiness * wobble.stretch;
    for (var i = 0; i < _n; i++) {
      _v[i] += a * math.cos(math.pi * 4 * (i / _n));
    }
    onWake?.call();
  }

  /// Pushes the edge inward around [position].
  void poke(Offset position, [double strength = 1]) {
    if (_n == 0) return;
    final sigma = (_size.shortestSide * 0.35).clamp(12.0, 60.0);
    final inv = 1 / (2 * sigma * sigma);
    final a = 110.0 * strength * squishiness * wobble.stretch;
    for (var i = 0; i < _n; i++) {
      final dx = position.dx - _bx[i], dy = position.dy - _by[i];
      _v[i] -= a * math.exp(-(dx * dx + dy * dy) * inv);
    }
    onWake?.call();
  }

  double get _squashAmplitude =>
      (_size.height * 0.06).clamp(1.5, 9.0) * squishiness;

  // ------------------------------------------------------------ stepping

  void _computeTargets() {
    final hover = _pressed ? null : _hover;
    final pointer = (_pressed && !_snapped) ? _pointer : null;
    if (hover == null && pointer == null) {
      _target.fillRange(0, _n, 0);
      return;
    }
    final shortest = _size.shortestSide;
    final hs = (shortest * 0.5).clamp(16.0, 70.0);
    final hInv = 1 / (2 * hs * hs);
    final bulge = 3.2 * squishiness * wobble.stretch;
    var pInv = 0.0, maxPull = 0.0;
    var anchor = Offset.zero;
    if (pointer != null) {
      // The grab point is where the pointer meets the body, so the edge
      // nearest the pointer follows it fully and its neighbours less.
      anchor = Offset(
        pointer.dx.clamp(0.0, _size.width),
        pointer.dy.clamp(0.0, _size.height),
      );
      final ps =
          (shortest * 0.35).clamp(14.0, 50.0) + _outsideDistance(pointer) * 0.3;
      pInv = 1 / (2 * ps * ps);
      maxPull = math.min(shortest * 0.5, 44.0) * squishiness * wobble.stretch;
    }
    for (var i = 0; i < _n; i++) {
      var t = 0.0;
      if (hover != null) {
        final dx = hover.dx - _bx[i], dy = hover.dy - _by[i];
        t += bulge * math.exp(-(dx * dx + dy * dy) * hInv);
      }
      if (pointer != null) {
        final ax = anchor.dx - _bx[i], ay = anchor.dy - _by[i];
        final w = math.exp(-(ax * ax + ay * ay) * pInv);
        final proj =
            (pointer.dx - _bx[i]) * _nx[i] + (pointer.dy - _by[i]) * _ny[i];
        t += proj > 0
            ? math.min(proj * 0.85, maxPull) * w
            : -2.5 * squishiness * w;
      }
      _target[i] = t;
    }
  }

  /// Advances only the clock (idle wobble, twinkle and sheen) by [dt] seconds.
  /// For surfaces whose springs are at rest; [step] does everything.
  void idle(double dt) {
    if (dt <= 0) return;
    _time += dt;
    _path = null;
    _revision++;
    notifyListeners();
  }

  /// Repaints the surface without advancing it.
  void refresh() => notifyListeners();

  /// Advances the simulation by [dt] seconds. Returns whether anything is
  /// still moving (the owner may stop its ticker when it returns false).
  bool step(double dt) {
    if (dt <= 0) return true;
    dt = math.min(dt, 1 / 30);
    _time += dt;
    if (_n == 0) return false;

    _computeTargets();
    final k = wobble.stiffness, c = wobble.damping, tension = wobble.tension;
    final ks = wobble.squashStiffness, cs = wobble.squashDamping;
    final steps = (dt * 240).ceil().clamp(1, 12);
    final h = dt / steps;
    final n = _n;
    final lo = -_maxIn, hi = _maxOut;

    for (var s = 0; s < steps; s++) {
      for (var i = 0; i < n; i++) {
        final lap =
            _d[i == 0 ? n - 1 : i - 1] + _d[i == n - 1 ? 0 : i + 1] - 2 * _d[i];
        _acc[i] = k * (_target[i] - _d[i]) + tension * lap - c * _v[i];
      }
      for (var i = 0; i < n; i++) {
        _v[i] += _acc[i] * h;
        var d = _d[i] + _v[i] * h;
        if (d < lo) {
          d = lo;
          _v[i] *= -0.3;
        } else if (d > hi) {
          d = hi;
          _v[i] *= -0.3;
        }
        _d[i] = d;
      }
      final sa = ks * (_squashTarget - _squash) - cs * _squashV;
      _squashV += sa * h;
      _squash += _squashV * h;
    }

    // Holographic tilt follows the pointer with a soft, critically damped spring.
    final p = _pointer ?? _hover;
    final tt = p == null
        ? Offset.zero
        : Offset(
            ((p.dx / _size.width) * 2 - 1).clamp(-1.2, 1.2),
            ((p.dy / _size.height) * 2 - 1).clamp(-1.2, 1.2),
          );
    final ta = (tt - _tilt) * 90.0 - _tiltV * 19.0;
    _tiltV += ta * dt;
    _tilt += _tiltV * dt;

    _path = null;

    var maxV = 0.0, maxErr = 0.0;
    for (var i = 0; i < n; i++) {
      final v = _v[i].abs();
      if (v > maxV) maxV = v;
      final e = (_d[i] - _target[i]).abs();
      if (e > maxErr) maxErr = e;
    }
    final settled =
        maxV < 0.05 &&
        maxErr < 0.03 &&
        _squashV.abs() < 0.05 &&
        (_squash - _squashTarget).abs() < 0.02 &&
        (_tilt - tt).distance < 0.002 &&
        _tiltV.distance < 0.01;
    if (settled) {
      for (var i = 0; i < n; i++) {
        _d[i] = _target[i];
        _v[i] = 0;
      }
      _squash = _squashTarget;
      _squashV = 0;
      _tilt = tt;
      _tiltV = Offset.zero;
    }
    _measurePeak();
    _revision++;
    notifyListeners();
    return !settled;
  }
}
