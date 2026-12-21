/// The fast path behind every rubber surface (internal).
///
/// Shadows, the lip, the groove and the reflections are a dozen blurred
/// strokes. Drawing them on every frame is what makes a page of rubber slow,
/// and they only ever depend on the surface's size and style. So they are
/// drawn once, into an image (a [RubberSkin]), and from then on a thin mesh
/// along the outline carries that image and bends with the soft body.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/scheduler.dart';

import 'rubber_color.dart';
import 'rubber_physics.dart';
import 'rubber_surface.dart';

/// Everything besides size that changes how a skin looks.
@immutable
class RubberSkinStyle {
  const RubberSkinStyle({
    required this.color,
    required this.finish,
    required this.glow,
    required this.elevation,
    required this.inset,
    required this.focusColor,
    required this.ringColor,
    required this.ringWidth,
    required this.scale,
  });

  final RubberColor color;
  final RubberFinish finish;
  final bool glow;
  final double elevation;
  final bool inset;

  /// Null when not focused.
  final Color? focusColor;
  final Color? ringColor;
  final double ringWidth;

  /// Image pixels per logical pixel.
  final double scale;

  /// How far shadows, glows and rings reach outside the outline.
  double get margin {
    var m = 4.0;
    if (elevation > 0 && !inset) {
      final e = math.min(elevation, 3.0);
      m = math.max(m, 2 + 3 * e + 2.6 * (4 + 4 * e));
      if (glow) m = math.max(m, 2.6 * (10 + 6 * e));
    }
    if (focusColor != null) m = math.max(m, 9);
    if (ringColor != null) m = math.max(m, ringWidth + 2);
    return m.ceilToDouble();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RubberSkinStyle &&
          other.finish == finish &&
          other.glow == glow &&
          other.elevation == elevation &&
          other.inset == inset &&
          other.focusColor == focusColor &&
          other.ringColor == ringColor &&
          other.ringWidth == ringWidth &&
          other.scale == scale &&
          other.color == color;

  @override
  int get hashCode => Object.hash(
    color,
    finish,
    glow,
    elevation,
    inset,
    focusColor,
    ringColor,
    ringWidth,
    scale,
  );
}

/// Draws the parts of a surface that go into its skin, at rest.
abstract interface class RubberSkinArtist {
  /// Whether there is anything under the rubber body.
  bool get hasUnder;

  /// Shadow, glow, rings and contour: everything under the rubber body.
  void paintUnder(Canvas canvas, RubberSim rest);

  /// Lip, groove, bevel, reflections and edge: everything over it.
  void paintOver(Canvas canvas, RubberSim rest);
}

// ---------------------------------------------------------------- geometry

/// Lip thickness of a surface.
double rubberLip(Size size) => (size.shortestSide * 0.075).clamp(2.5, 8.0);

/// The frame around a rounded rectangle, cut into pieces.
///
/// The pieces run clockwise from the top-left end of the top edge: straight
/// edges and corners, and the sides again in [chunks] so that a tall skin
/// packs into a compact image. A place on the frame is a piece, a fraction
/// along it and an offset from the edge, which means the same thing on a
/// frame of another size: that is how a skin stretches while a surface is
/// still changing size.
class _Frame {
  _Frame(Size size, double radius, this.margin, this.chunks)
    : w = size.width,
      h = size.height,
      r = radius {
    final shortest = size.shortestSide;
    band = math.min(shortest / 2, math.max(26.0, rubberLip(size) * 2.6 + 10));
    rigid = math.min(rubberLip(size) * 2 + 1, band * 0.45);
    cap = chunks == 0 ? r : math.min(h / 2, math.max(r, band) + 1);
    final ew = math.max(0.0, w - 2 * r), eh = math.max(0.0, h - 2 * r);
    _q = math.pi * r / 2;
    perimeter = math.max(1e-6, 2 * ew + 2 * eh + 4 * _q);
    final end = math.max(0.0, cap - r), side = math.max(0.0, h - 2 * cap);
    lengths = [
      ew, _q, end, //
      for (var i = 0; i < chunks; i++) side / chunks,
      if (chunks == 0) eh else end,
      _q, ew, _q, end, //
      for (var i = 0; i < chunks; i++) side / chunks,
      if (chunks == 0) eh else end,
      _q,
    ];
    // Unchunked sides are a single piece; the "end" pieces stay empty.
    if (chunks == 0) {
      lengths[2] = 0;
      lengths[_leftEnd] = 0;
    }
    starts = List<double>.filled(lengths.length, 0);
    for (var i = 1; i < lengths.length; i++) {
      starts[i] = starts[i - 1] + lengths[i - 1];
    }
  }

  final double w, h, r, margin;
  final int chunks;

  /// How deep the shading reaches, and how much of that moves with the edge.
  late final double band, rigid;

  /// Height of the pieces at the top and bottom.
  late final double cap;
  late final double _q;
  late final double perimeter;
  late final List<double> lengths, starts;

  int get pieces => lengths.length;
  int get _rightEnd => 3 + chunks;
  int get _bottom => _rightEnd + 2;
  int get _leftEnd => _bottom + 2;

  bool isCorner(int i) =>
      i == 1 || i == _rightEnd + 1 || i == _bottom + 1 || i == pieces - 1;

  /// The image region piece [i] is drawn in: 0 the top (or everything), 1 the
  /// bottom, then the right and left chunks.
  int region(int i) {
    if (chunks == 0) return 0;
    if (i <= 2 || i >= pieces - 2) return 0;
    if (i < _rightEnd) return 2 + (i - 3);
    if (i <= _leftEnd) return 1;
    return 2 + chunks + (i - _leftEnd - 1);
  }

  int get regions => chunks == 0 ? 1 : 2 + 2 * chunks;

  /// The part of the surface that region [k] shows.
  Rect regionRect(int k) {
    final m = margin;
    if (chunks == 0) return Rect.fromLTRB(-m, -m, w + m, h + m);
    if (k == 0) return Rect.fromLTRB(-m, -m, w + m, cap);
    if (k == 1) return Rect.fromLTRB(-m, h - cap, w + m, h + m);
    final side = (h - 2 * cap) / chunks;
    final i = k - 2;
    if (i < chunks) {
      final top = cap + side * i;
      return Rect.fromLTRB(w - band - 1, top, w + m, top + side);
    }
    final bottom = h - cap - side * (i - chunks);
    return Rect.fromLTRB(-m, bottom - side, band + 1, bottom);
  }

  /// Outward normal at fraction [f] of piece [i].
  Offset normal(int i, double f) {
    if (i == 0) return const Offset(0, -1);
    if (i == _bottom) return const Offset(0, 1);
    if (isCorner(i)) {
      final quarter = i == 1
          ? -1
          : (i == _rightEnd + 1 ? 0 : (i == _bottom + 1 ? 1 : 2));
      final a = (quarter + f) * math.pi / 2;
      return Offset(math.cos(a), math.sin(a));
    }
    return i <= _rightEnd ? const Offset(1, 0) : const Offset(-1, 0);
  }

  /// The place [out] pixels outside (negative: inside) the edge, at fraction
  /// [f] of piece [i].
  Offset at(int i, double f, double out) {
    final n = normal(i, f);
    final s = lengths[i] * f;
    double x, y;
    if (isCorner(i)) {
      x = (i == 1 || i == _rightEnd + 1 ? w - r : r) + n.dx * (r + out);
      y = (i == 1 || i == pieces - 1 ? r : h - r) + n.dy * (r + out);
    } else if (i == 0) {
      x = r + s;
      y = -out;
    } else if (i == _bottom) {
      x = w - r - s;
      y = h + out;
    } else if (i <= _rightEnd) {
      x = w + out;
      y = r + (starts[i] - starts[2]) + s;
    } else {
      x = -out;
      y = h - r - (starts[i] - starts[_leftEnd]) - s;
    }
    if (out < 0) {
      // Deep inside a corner everything meets at the corner of the inset box.
      final d = math.min(-out, math.min(w, h) / 2);
      x = x.clamp(d, w - d);
      y = y.clamp(d, h - d);
    }
    return Offset(x, y);
  }
}

// -------------------------------------------------------------------- skin

/// The shading of one surface, drawn once.
class RubberSkin {
  RubberSkin._(
    this.style,
    this.size,
    this.radius,
    this._frame,
    this._image,
    this._places,
    double overTop,
    this._hasUnder,
  ) {
    ui.ImageShader shader(double dy) => ui.ImageShader(
      _image,
      TileMode.clamp,
      TileMode.clamp,
      Float64List(16)
        ..[0] = 1
        ..[5] = 1
        ..[10] = 1
        ..[13] = -dy
        ..[15] = 1,
      filterQuality: FilterQuality.low,
    );
    _under = Paint()
      ..isAntiAlias = false
      ..shader = shader(0);
    _over = Paint()
      ..isAntiAlias = false
      ..shader = shader(overTop);
  }

  final RubberSkinStyle style;
  final Size size;
  final double radius;
  final _Frame _frame;
  final ui.Image _image;

  /// Top-left of every region in the image, in image pixels.
  final List<Offset> _places;
  final bool _hasUnder;
  late final Paint _under, _over;
  Duration _used = Duration.zero;
  bool _disposed = false;

  int get bytes => _image.width * _image.height * 4;

  static const _pad = 1.0;

  /// Draws [artist]'s shading into an image. Null if it would be too big.
  static RubberSkin? _bake(
    RubberSkinStyle style,
    Size size,
    double radius,
    RubberSkinArtist artist,
  ) {
    final margin = style.margin;
    final whole = _Frame(size, radius, margin, 0);
    // Large surfaces are hollow: keep only the frame.
    final tall = size.height - 2 * (math.max(whole.r, whole.band) + 1);
    var frame = whole;
    var scale = style.scale;
    var layout = _pack(whole, scale);
    if (tall > 96 && whole.band * 2 < size.shortestSide) {
      final cut = _Frame(size, radius, margin, (tall / 240).ceil());
      final packed = _pack(cut, scale);
      if (packed.area < layout.area * 0.8) {
        frame = cut;
        layout = packed;
      }
    }
    final layers = artist.hasUnder ? 2 : 1;
    // Stay within what every GPU can hold.
    const maxSide = 4096.0, maxArea = 6.0e6;
    final shrink = [
      1.0,
      maxSide / layout.width,
      maxSide / (layout.height * layers),
      math.sqrt(maxArea / (layout.area * layers)),
    ].reduce(math.min);
    if (shrink < 1) {
      scale *= shrink * 0.98;
      if (scale < 0.5) return null;
      layout = _pack(frame, scale);
    }

    final rest = RubberSim()..layout(size, radius);
    final overTop = (layout.height * (layers - 1)).ceilToDouble();
    final width = layout.width.ceil();
    final height = (overTop + layout.height).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    void draw(double top, void Function(Canvas, RubberSim) paint) {
      for (var k = 0; k < frame.regions; k++) {
        final rect = frame.regionRect(k);
        final place = layout.places[k];
        canvas
          ..save()
          ..translate(place.dx, place.dy + top)
          ..scale(scale)
          ..translate(-rect.left, -rect.top)
          ..clipRect(rect.inflate(_pad / scale), doAntiAlias: false);
        paint(canvas, rest);
        canvas.restore();
      }
    }

    if (artist.hasUnder) draw(0, artist.paintUnder);
    draw(overTop, artist.paintOver);
    final picture = recorder.endRecording();
    try {
      final image = picture.toImageSync(width, height);
      return RubberSkin._(
        style,
        size,
        radius,
        frame,
        image,
        layout.places,
        overTop,
        artist.hasUnder,
      ).._scale = scale;
    } finally {
      picture.dispose();
      rest.dispose();
    }
  }

  late final double _scale;

  /// Arranges the regions of [frame] in rows.
  static ({List<Offset> places, double width, double height, double area})
  _pack(_Frame frame, double scale) {
    final places = <Offset>[];
    final rects = [for (var k = 0; k < frame.regions; k++) frame.regionRect(k)];
    final width = (rects[0].width * scale).ceilToDouble() + _pad * 2;
    var x = 0.0, y = 0.0, row = 0.0;
    for (final r in rects) {
      final cw = (r.width * scale).ceilToDouble() + _pad * 2;
      final ch = (r.height * scale).ceilToDouble() + _pad * 2;
      if (x > 0 && x + cw > width) {
        x = 0;
        y += row;
        row = 0;
      }
      places.add(Offset(x + _pad, y + _pad));
      x += cw;
      row = math.max(row, ch);
    }
    final height = y + row;
    return (places: places, width: width, height: height, area: width * height);
  }

  /// Where a place on the frame is in the image.
  Offset _texel(int piece, double f, double out) {
    final k = _frame.region(piece);
    final p = _frame.at(piece, f, out) - _frame.regionRect(k).topLeft;
    return _places[k] + p * _scale;
  }

  void _dispose() {
    _disposed = true;
    _under.shader?.dispose();
    _over.shader?.dispose();
    _image.dispose();
  }
}

// -------------------------------------------------------------------- mesh

/// Rings of vertices along the outline: outside the shadow, at the lip (both
/// glued to the edge) and at the end of the shading (at rest). Corners sharper
/// than the lip need one more ring, right on the edge, to bend cleanly.
class _Mesh {
  _Mesh(RubberSkin skin, Size size, double radius)
    : frame = _Frame(size, radius, skin._frame.margin, skin._frame.chunks) {
    final from = skin._frame;
    _rings = frame.r < frame.rigid ? 4 : 3;
    final rings = _rings, lip = rings - 2;
    // Corners count even with a zero radius: their normals still turn.
    final counts = <int>[];
    var columns = 0;
    for (var i = 0; i < frame.pieces; i++) {
      final len = frame.lengths[i];
      final n = len <= 0 && from.lengths[i] <= 0 && !frame.isCorner(i)
          ? 0
          : frame.isCorner(i)
          ? (len / 6).ceil().clamp(rings == 4 ? 6 : 3, 20)
          : (len / 6).ceil().clamp(1, 72);
      counts.add(n);
      if (n > 0) columns += n + 1;
    }
    _edge = EdgeSampler(columns);
    _rest = Float32List(columns * rings * 2);
    _normals = Float32List(columns * 2);
    _texels = Float32List(columns * rings * 2);
    _positions = Float32List(columns * rings * 2);
    final quads = <int>[];
    var c = 0;
    for (var i = 0; i < frame.pieces; i++) {
      final n = counts[i];
      if (n == 0) continue;
      for (var j = 0; j <= n; j++, c++) {
        final f = j / n;
        _edge.place(
          c,
          (frame.starts[i] + frame.lengths[i] * f) / frame.perimeter,
        );
        final normal = frame.normal(i, f);
        _normals[c * 2] = normal.dx;
        _normals[c * 2 + 1] = normal.dy;
        for (var ring = 0; ring < rings; ring++) {
          final p = frame.at(i, f, _offset(frame, ring));
          final t = skin._texel(i, f, _offset(from, ring));
          final o = (c * rings + ring) * 2;
          _rest[o] = p.dx;
          _rest[o + 1] = p.dy;
          _texels[o] = t.dx;
          _texels[o + 1] = t.dy;
        }
        if (j == n) continue;
        for (var ring = 0; ring < rings - 1; ring++) {
          final a = c * rings + ring, b = a + rings;
          quads.addAll([a, b, b + 1, a, b + 1, a + 1]);
        }
      }
    }
    _indices = Uint16List.fromList(quads);

    if (rings == 3) return;

    // Under a corner sharper than the lip, the ends of both edges meet in one
    // point at the lip. They follow the edge right above that point, and the
    // corner blends from one to the other.
    bool meet(int a, int b) {
      final p = (a * rings + lip) * 2, q = (b * rings + lip) * 2;
      return _rest[p] == _rest[q] && _rest[p + 1] == _rest[q + 1];
    }

    _lead = Int32List(columns);
    _next = Int32List(columns);
    _blend = Float32List(columns);
    for (var i = 0; i < columns; i++) {
      _lead[i] = _next[i] = i;
    }
    var start = 0;
    for (var i = 0; i < frame.pieces; i++) {
      final n = counts[i];
      if (n == 0) continue;
      if (frame.isCorner(i)) {
        var before = start, after = start + n;
        while (meet((before - 1) % columns, start) && start - before < 40) {
          before--;
        }
        while (meet((after + 1) % columns, start + n) && after - start < 60) {
          after++;
        }
        for (var k = before; k <= after; k++) {
          _lead[k % columns] = before % columns;
          _next[k % columns] = after % columns;
          _blend[k % columns] = ((k - start) / n).clamp(0.0, 1.0);
        }
      }
      start += n + 1;
    }
  }

  double _offset(_Frame f, int ring) {
    if (ring == 0) return f.margin;
    if (ring == _rings - 1) return -f.band;
    return ring == _rings - 2 ? -f.rigid : 0;
  }

  final _Frame frame;
  late final int _rings;
  late final EdgeSampler _edge;
  late final Float32List _rest, _normals, _texels, _positions;
  late final Uint16List _indices;

  /// With four rings, the columns that each column follows at the lip, and how
  /// far it is from the first to the second.
  late final Int32List _lead, _next;
  late final Float32List _blend;

  ui.Vertices build(RubberSim sim) {
    sim.sampleEdge(_edge);
    final d = _edge.displacement;
    final rest = _rest, pos = _positions, normals = _normals;
    var o = 0;
    for (var c = 0; c < d.length; c++) {
      final nx = normals[c * 2], ny = normals[c * 2 + 1];
      final edge = d[c];
      var lip = edge;
      pos[o] = rest[o] + nx * edge;
      pos[o + 1] = rest[o + 1] + ny * edge;
      o += 2;
      if (_rings == 4) {
        pos[o] = rest[o] + nx * edge;
        pos[o + 1] = rest[o + 1] + ny * edge;
        o += 2;
        lip = d[_lead[c]];
        lip += (d[_next[c]] - lip) * _blend[c];
      }
      pos[o] = rest[o] + nx * lip;
      pos[o + 1] = rest[o + 1] + ny * lip;
      pos[o + 2] = rest[o + 2];
      pos[o + 3] = rest[o + 3];
      o += 4;
    }
    return ui.Vertices.raw(
      VertexMode.triangles,
      pos,
      textureCoordinates: _texels,
      indices: _indices,
    );
  }

  /// The hollow middle that the mesh leaves open, or null if there is none.
  RRect? get middle {
    final b = frame.band;
    if (frame.w - 2 * b < 1 || frame.h - 2 * b < 1) return null;
    return RRect.fromLTRBR(
      b,
      b,
      frame.w - b,
      frame.h - b,
      Radius.circular(math.max(0, frame.r - b)),
    );
  }
}

/// A surface's hold on its current skin.
class RubberSkinSlot {
  RubberSkin? _skin;
  _Mesh? _mesh;
  ui.Vertices? _vertices;
  int _revision = -1;

  RubberSkinStyle? _wantStyle;
  Size _wantSize = Size.zero;
  double _wantRadius = 0;
  Duration _since = Duration.zero;

  /// Notes what the surface should look like now, and returns since when.
  Duration _want(
    RubberSkinStyle style,
    Size size,
    double radius,
    Duration now,
  ) {
    if (style != _wantStyle || size != _wantSize || radius != _wantRadius) {
      _wantStyle = style;
      _wantSize = size;
      _wantRadius = radius;
      _since = now;
    }
    return _since;
  }

  /// The part of the surface the mesh doesn't cover.
  RRect? get middle => _mesh?.middle;

  void _use(RubberSkin skin, Size size, double radius) {
    if (identical(skin, _skin) &&
        _mesh != null &&
        _mesh!.frame.w == size.width &&
        _mesh!.frame.h == size.height &&
        _mesh!.frame.r == radius) {
      return;
    }
    _skin = skin;
    _mesh = _Mesh(skin, size, radius);
    _drop();
  }

  void _drop() {
    _vertices?.dispose();
    _vertices = null;
    _revision = -1;
  }

  ui.Vertices _bend(RubberSim sim) {
    if (_vertices == null || _revision != sim.revision) {
      _vertices?.dispose();
      _vertices = _mesh!.build(sim);
      _revision = sim.revision;
    }
    return _vertices!;
  }

  /// Draws everything under the rubber body.
  void paintUnder(Canvas canvas, RubberSim sim) {
    if (!_skin!._hasUnder) return;
    canvas.drawVertices(_bend(sim), BlendMode.modulate, _skin!._under);
  }

  /// Draws everything over it.
  void paintOver(Canvas canvas, RubberSim sim) {
    canvas.drawVertices(_bend(sim), BlendMode.modulate, _skin!._over);
  }
}

// ------------------------------------------------------------------- cache

/// Bakes skins, shares them between surfaces that look the same and drops the
/// ones nobody has used for a while.
abstract final class RubberSkins {
  /// Turn off to paint every surface from scratch on every frame.
  @visibleForTesting
  static bool enabled = true;

  /// Skins kept before unused ones are dropped, in bytes.
  static const int _budget = 72 << 20;

  /// Never hold more than this, even if every skin is in use.
  static const int _limit = 192 << 20;

  /// Time per frame that may go into baking.
  static const int _bakeMicros = 14000;

  /// How long a new size has to hold before the skin is redrawn for it.
  static const Duration _settle = Duration(milliseconds: 90);

  static final Expando<RubberSkinSlot> _slots = Expando();
  static final Map<(RubberSkinStyle, Size, double), RubberSkin> _skins = {};
  static int _bytes = 0;

  // Images can't be made here: always paint from scratch.
  static bool _broken = false;

  static Duration _frame = const Duration(microseconds: -1);
  static int _spent = 0;

  static final Set<RubberSim> _waiting = {};

  /// Number of skins drawn so far.
  @visibleForTesting
  static int bakes = 0;

  static bool get _on => enabled && !_broken;

  /// The slot of [sim] with a skin to paint [style] with, or null if the
  /// surface has to be painted from scratch this time.
  static RubberSkinSlot? resolve(
    RubberSim sim,
    RubberSkinStyle style,
    RubberSkinArtist artist,
  ) {
    if (!_on) return null;
    final slot = _slots[sim] ??= RubberSkinSlot();
    final size = sim.size, radius = sim.radius;
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;

    var current = slot._skin;
    if (current != null && current._disposed) current = null;
    // The old skin can stretch to a new size, but not turn into a new look.
    final stretchable = current != null && current.style == style;
    if (stretchable && current.size == size && current.radius == radius) {
      current._used = now;
      slot._want(style, size, radius, now);
      slot._use(current, size, radius);
      return slot;
    }

    final fresh = slot._wantStyle == null;
    final sameStyle = slot._wantStyle == style;
    final since = slot._want(style, size, radius, now);

    final key = (style, size, radius);
    var skin = _skins[key];
    if (skin == null) {
      final bake = stretchable
          // Mid-animation the old skin stretches; redraw once it settles.
          ? now - since >= _settle || _distorts(current, size, radius)
          // A new look: draw it, unless it is different on every frame.
          : fresh || sameStyle;
      var later = !bake;
      if (bake) {
        if (now != _frame) {
          _frame = now;
          _spent = 0;
        }
        if (_spent > _bakeMicros) {
          later = true;
        } else {
          skin = _bake(key, artist, now);
        }
      }
      if (later) _paintAgain(sim);
      skin ??= stretchable ? current : null;
      if (skin == null) return null;
    }
    skin._used = now;
    slot._use(skin, size, radius);
    return slot;
  }

  /// Whether stretching [skin] this far would show.
  static bool _distorts(RubberSkin skin, Size size, double radius) {
    bool far(double a, double b, double by) =>
        math.max(a, b) > math.min(a, b) * by + 2;
    return far(skin.size.width, size.width, 2) ||
        far(skin.size.height, size.height, 2) ||
        far(skin.radius, radius, 1.3);
  }

  static RubberSkin? _bake(
    (RubberSkinStyle, Size, double) key,
    RubberSkinArtist artist,
    Duration now,
  ) {
    _trim(now);
    if (_bytes > _limit) return null;
    final watch = Stopwatch()..start();
    RubberSkin? skin;
    try {
      skin = RubberSkin._bake(key.$1, key.$2, key.$3, artist);
    } on Object catch (error, stack) {
      _broken = true;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'rubber_ui',
          context: ErrorDescription('while caching the look of a surface'),
        ),
      );
    }
    _spent += watch.elapsedMicroseconds;
    if (skin == null) return null;
    bakes++;
    _bytes += skin.bytes;
    return _skins[key] = skin;
  }

  /// Drops the least recently used skins that nobody needs right now. A
  /// surface that still held one gets a new one when it next paints.
  static void _trim(Duration now) {
    if (_bytes <= _budget) return;
    final old = [
      for (final e in _skins.entries)
        if (now - e.value._used > const Duration(seconds: 2)) e,
    ]..sort((a, b) => a.value._used.compareTo(b.value._used));
    for (final MapEntry(:key, value: skin) in old) {
      if (_bytes <= _budget * 0.75) break;
      _skins.remove(key);
      _bytes -= skin.bytes;
      skin._dispose();
    }
  }

  /// Paints [sim] again on the next frame.
  static void _paintAgain(RubberSim sim) {
    if (_waiting.isEmpty) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        final sims = _waiting.toList();
        _waiting.clear();
        for (final s in sims) {
          s.refresh();
        }
      });
    }
    _waiting.add(sim);
  }

  /// Lets go of what [sim] holds. Call before disposing it.
  static void release(RubberSim sim) {
    _waiting.remove(sim);
    _slots[sim]?._drop();
    _slots[sim] = null;
  }
}

// ----------------------------------------------------------------- sprites

enum _Shape {
  dot([1.25, 2.5, 5, 10, 20, 40], 1, 2),
  star([6, 12, 24, 48], 1, 2),
  halo([4, 9, 20], 3, 1),
  // Capsules, from round ones to long ones.
  capsule0([2.5, 5, 10], 2.5, 2),
  capsule1([2.5, 5, 10], 3, 2),
  capsule2([2.5, 5, 10], 3.5, 2),
  capsule3([2.5, 5, 10], 4, 2),
  capsule4([2.5, 5, 10], 4.5, 2),
  capsule5([2.5, 5, 10], 5, 2);

  const _Shape(this.radii, this.reach, this.detail);

  /// The sizes it is drawn in, so that sprites are never scaled much.
  final List<double> radii;

  /// Space it needs, as a multiple of its radius.
  final double reach;

  bool get isCapsule => index >= capsule0.index;

  /// Half the straight part of a capsule of radius [r].
  double _half(double r) => r * (reach - 1);

  /// Image pixels wanted per screen pixel. Sharp shapes need more than one to
  /// stay sharp between pixels.
  final double detail;
}

/// The shared image that [RubberSpriteBatch] draws from.
class _SpriteSheet {
  _SpriteSheet._(this.image, this.cells);

  factory _SpriteSheet() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final cells = <List<Rect>>[];
    const width = 512.0;
    var x = 0.0, y = 0.0, row = 0.0;
    for (final shape in _Shape.values) {
      final sizes = <Rect>[];
      for (final r in shape.radii) {
        final side = (r * shape.reach).ceilToDouble() * 2 + 4;
        // Capsules lie flat, so their cells do too.
        final high = shape.isCapsule ? r.ceilToDouble() * 2 + 4 : side;
        if (x + side > width) {
          x = 0;
          y += row;
          row = 0;
        }
        final cell = Rect.fromLTWH(x, y, side, high);
        _paint(canvas, shape, cell.center, r, 0, const Color(0xFFFFFFFF));
        sizes.add(cell);
        x += side;
        row = math.max(row, high);
      }
      cells.add(sizes);
    }
    final picture = recorder.endRecording();
    try {
      return _SpriteSheet._(
        picture.toImageSync(width.ceil(), (y + row).ceil()),
        cells,
      );
    } finally {
      picture.dispose();
    }
  }

  static _SpriteSheet? _instance;
  static _SpriteSheet? get instance =>
      RubberSkins._on ? _instance ??= _SpriteSheet() : null;

  final ui.Image image;
  final List<List<Rect>> cells;

  static void _paint(
    Canvas canvas,
    _Shape shape,
    Offset center,
    double r,
    double angle,
    Color color,
  ) {
    final paint = Paint()..color = color;
    switch (shape) {
      case _Shape.dot:
        canvas.drawCircle(center, r, paint);
      case _Shape.star:
        canvas.drawPath(RubberGlitterTexture.starPath(center, r), paint);
      case _Shape.halo:
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.7);
        canvas.drawCircle(center, r * 0.9, paint);
      default:
        final half = Offset(math.cos(angle), math.sin(angle)) * shape._half(r);
        paint
          ..strokeWidth = r * 2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(center - half, center + half, paint);
    }
  }
}

/// Draws many dots, sparkles and soft halos in one go.
class RubberSpriteBatch {
  RubberSpriteBatch._();

  /// Starts a batch of at most [capacity] sprites on [canvas], which has
  /// [pixelRatio] device pixels per unit. Call [end] before starting another.
  factory RubberSpriteBatch.begin(
    Canvas canvas, {
    required double pixelRatio,
    required int capacity,
  }) {
    final batch = _shared;
    if (batch._colors.length < capacity) {
      batch
        .._transforms = Float32List(capacity * 4)
        .._rects = Float32List(capacity * 4)
        .._colors = Int32List(capacity);
    }
    return batch
      .._canvas = canvas
      .._scale = pixelRatio
      .._sheet = _SpriteSheet.instance
      .._count = 0;
  }

  static final RubberSpriteBatch _shared = RubberSpriteBatch._();
  static final Paint _paint = Paint()..filterQuality = FilterQuality.low;

  Float32List _transforms = Float32List(0), _rects = Float32List(0);
  Int32List _colors = Int32List(0);
  int _count = 0;
  Canvas? _canvas;
  _SpriteSheet? _sheet;
  double _scale = 1;

  /// A round dot of radius [r].
  void dot(double x, double y, double r, int argb) =>
      _add(_Shape.dot, x, y, r, argb);

  /// A four-point sparkle of radius [r].
  void star(double x, double y, double r, int argb) =>
      _add(_Shape.star, x, y, r, argb);

  /// The blurred glow behind a sparkle of radius [r].
  void halo(double x, double y, double r, int argb) =>
      _add(_Shape.halo, x, y, r, argb);

  /// A capsule of radius [r] around a line of length [half] * 2, turned by
  /// [angle].
  void capsule(
    double x,
    double y,
    double r,
    double half,
    double angle,
    int argb,
  ) {
    final i = ((half / r + 1 - _Shape.capsule0.reach) * 2).round();
    final shape = _Shape.values[_Shape.capsule0.index + i.clamp(0, 5)];
    _add(shape, x, y, r, argb, angle);
  }

  void _add(
    _Shape shape,
    double x,
    double y,
    double r,
    int argb, [
    double angle = 0,
  ]) {
    final sheet = _sheet;
    if (sheet == null) {
      _SpriteSheet._paint(_canvas!, shape, Offset(x, y), r, angle, Color(argb));
      return;
    }
    final radii = shape.radii;
    var i = 0;
    final wanted = r * _scale * shape.detail;
    while (i < radii.length - 1 && radii[i] < wanted) {
      i++;
    }
    final cell = sheet.cells[shape.index][i];
    final scale = r / radii[i];
    final cx = cell.width / 2, cy = cell.height / 2;
    final cos = angle == 0 ? scale : scale * math.cos(angle);
    final sin = angle == 0 ? 0.0 : scale * math.sin(angle);
    final o = _count * 4;
    _transforms[o] = cos;
    _transforms[o + 1] = sin;
    _transforms[o + 2] = x - cos * cx + sin * cy;
    _transforms[o + 3] = y - sin * cx - cos * cy;
    _rects[o] = cell.left;
    _rects[o + 1] = cell.top;
    _rects[o + 2] = cell.right;
    _rects[o + 3] = cell.bottom;
    _colors[_count++] = argb;
  }

  /// Draws everything that was added.
  void end() {
    final canvas = _canvas, sheet = _sheet;
    _canvas = null;
    if (canvas == null || sheet == null || _count == 0) return;
    canvas.drawRawAtlas(
      sheet.image,
      Float32List.sublistView(_transforms, 0, _count * 4),
      Float32List.sublistView(_rects, 0, _count * 4),
      Int32List.sublistView(_colors, 0, _count),
      BlendMode.modulate,
      null,
      _paint,
    );
  }
}

// ------------------------------------------------------------------- grain

/// Fine specks from a small image that repeats.
abstract final class RubberGrain {
  /// Side of the repeating tile.
  static const double size = 160;
  static const double _scale = 2;

  static final Map<int, ui.ImageShader> _tiles = {};

  /// Fills [rect] with [specks] per square pixel of [color].
  static void paint(
    Canvas canvas,
    Rect rect, {
    required double specks,
    required Color color,
    required Offset shift,
  }) {
    // Densities within a tenth of each other share a tile.
    final step = (math.log(specks) / math.log(1.1)).round();
    final count = (math.pow(1.1, step) * size * size).round();
    if (!RubberSkins._on) {
      canvas
        ..save()
        ..clipRect(rect)
        ..translate(shift.dx, shift.dy);
      for (var x = -2; x * size < rect.right; x++) {
        for (var y = -2; y * size < rect.bottom; y++) {
          canvas
            ..save()
            ..translate(x * size, y * size);
          _specks(canvas, count, step, color);
          canvas.restore();
        }
      }
      canvas.restore();
      return;
    }
    if (_tiles.length > 24) _tiles.clear();
    final shader = _tiles[step] ??= _tile(count, step);
    canvas
      ..save()
      ..translate(shift.dx, shift.dy)
      ..drawRect(
        rect.shift(-shift),
        Paint()
          ..shader = shader
          ..colorFilter = ColorFilter.mode(color, BlendMode.modulate),
      )
      ..restore();
  }

  static void _specks(Canvas canvas, int count, int seed, Color color) {
    final random = math.Random(seed);
    final points = Float32List(count * 2);
    for (var i = 0; i < points.length; i++) {
      points[i] = 0.55 + random.nextDouble() * (size - 1.1);
    }
    canvas.drawRawPoints(
      ui.PointMode.points,
      points,
      Paint()
        ..color = color
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );
  }

  static ui.ImageShader _tile(int count, int seed) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(_scale);
    _specks(canvas, count, seed, const Color(0xFFFFFFFF));
    final picture = recorder.endRecording();
    const side = size * _scale;
    final image = picture.toImageSync(side.toInt(), side.toInt());
    picture.dispose();
    return ui.ImageShader(
      image,
      TileMode.repeated,
      TileMode.repeated,
      Float64List(16)
        ..[0] = 1 / _scale
        ..[5] = 1 / _scale
        ..[10] = 1
        ..[15] = 1,
      filterQuality: FilterQuality.low,
    );
  }
}
