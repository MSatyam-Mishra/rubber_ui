import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// One named series of values for [RubberBarChart], [RubberLineChart] and
/// [RubberAreaChart] (one value per category label).
@immutable
class RubberChartSeries {
  const RubberChartSeries({
    required this.name,
    required this.values,
    this.color,
  });

  final String name;
  final List<double> values;

  /// Rubber of the series. Defaults to [RubberColor.palette] in order.
  final RubberColor? color;
}

/// One piece of a [RubberPieChart].
@immutable
class RubberChartSlice {
  const RubberChartSlice({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final double value;

  /// Rubber of the slice. Defaults to [RubberColor.palette] in order.
  final RubberColor? color;
}

/// Formats a value for axes, tooltips and centre labels.
typedef RubberChartFormatter = String Function(double value);

/// Glossy rubber columns that grow in with an elastic overshoot and jiggle.
///
/// Several [series] make grouped bars, or stacked ones with [stacked].
/// Hovering a category makes its bars bulge and shows a small rubber
/// tooltip with the values. Grid lines are drawn as subtle grooves.
class RubberBarChart extends StatelessWidget {
  const RubberBarChart({
    super.key,
    required this.labels,
    required this.series,
    this.stacked = false,
    this.height = 260,
    this.maxBarWidth = 34,
    this.showGrid = true,
    this.showYAxis = true,
    this.showLegend = true,
    this.showTooltip = true,
    this.valueFormatter,
    this.labelFormatter,
    this.animate = true,
    this.semanticLabel,
  });

  /// Category labels along the x axis.
  final List<String> labels;
  final List<RubberChartSeries> series;

  /// Stack the series on top of each other instead of side by side.
  final bool stacked;

  /// Height of the plot including the axis labels.
  final double height;
  final double maxBarWidth;
  final bool showGrid;
  final bool showYAxis;
  final bool showLegend;
  final bool showTooltip;
  final RubberChartFormatter? valueFormatter;

  /// Shortens category labels on the axis (e.g. "January" -> "Jan").
  final String Function(String label)? labelFormatter;

  /// Grow the bars in when first shown.
  final bool animate;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _CartesianChart(
    kind: _ChartKind.bar,
    labels: labels,
    series: series,
    stacked: stacked,
    height: height,
    maxBarWidth: maxBarWidth,
    showGrid: showGrid,
    showYAxis: showYAxis,
    showLegend: showLegend,
    showTooltip: showTooltip,
    valueFormatter: valueFormatter,
    labelFormatter: labelFormatter,
    animate: animate,
    semanticLabel: semanticLabel,
    curved: false,
    showDots: false,
  );
}

/// Glossy rubber lines with rubber dots that pop when their category is
/// hovered. The line rises into place with a jelly wave.
class RubberLineChart extends StatelessWidget {
  const RubberLineChart({
    super.key,
    required this.labels,
    required this.series,
    this.height = 260,
    this.curved = true,
    this.showDots = true,
    this.showGrid = true,
    this.showYAxis = true,
    this.showLegend = true,
    this.showTooltip = true,
    this.valueFormatter,
    this.labelFormatter,
    this.animate = true,
    this.semanticLabel,
  });

  final List<String> labels;
  final List<RubberChartSeries> series;
  final double height;

  /// Smooth (monotone) curves instead of straight segments.
  final bool curved;

  /// Rubber dots on every point (hovered points always pop).
  final bool showDots;
  final bool showGrid;
  final bool showYAxis;
  final bool showLegend;
  final bool showTooltip;
  final RubberChartFormatter? valueFormatter;
  final String Function(String label)? labelFormatter;
  final bool animate;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _CartesianChart(
    kind: _ChartKind.line,
    labels: labels,
    series: series,
    stacked: false,
    height: height,
    maxBarWidth: 0,
    showGrid: showGrid,
    showYAxis: showYAxis,
    showLegend: showLegend,
    showTooltip: showTooltip,
    valueFormatter: valueFormatter,
    labelFormatter: labelFormatter,
    animate: animate,
    semanticLabel: semanticLabel,
    curved: curved,
    showDots: showDots,
  );
}

/// Like [RubberLineChart] with a holographic gradient fill under each line.
/// Set [stacked] to pile the series up.
class RubberAreaChart extends StatelessWidget {
  const RubberAreaChart({
    super.key,
    required this.labels,
    required this.series,
    this.stacked = false,
    this.height = 260,
    this.curved = true,
    this.showDots = false,
    this.showGrid = true,
    this.showYAxis = true,
    this.showLegend = true,
    this.showTooltip = true,
    this.valueFormatter,
    this.labelFormatter,
    this.animate = true,
    this.semanticLabel,
  });

  final List<String> labels;
  final List<RubberChartSeries> series;
  final bool stacked;
  final double height;
  final bool curved;
  final bool showDots;
  final bool showGrid;
  final bool showYAxis;
  final bool showLegend;
  final bool showTooltip;
  final RubberChartFormatter? valueFormatter;
  final String Function(String label)? labelFormatter;
  final bool animate;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _CartesianChart(
    kind: _ChartKind.area,
    labels: labels,
    series: series,
    stacked: stacked,
    height: height,
    maxBarWidth: 0,
    showGrid: showGrid,
    showYAxis: showYAxis,
    showLegend: showLegend,
    showTooltip: showTooltip,
    valueFormatter: valueFormatter,
    labelFormatter: labelFormatter,
    animate: animate,
    semanticLabel: semanticLabel,
    curved: curved,
    showDots: showDots,
  );
}

/// A pie or donut of rubber segments. Hovering a segment springs it outward
/// with a wobble and shows its value; the donut can show a centre label
/// (the total by default).
class RubberPieChart extends StatefulWidget {
  const RubberPieChart({
    super.key,
    required this.slices,
    this.donut = true,
    this.innerRadius = 0.6,
    this.size = 240,
    this.center,
    this.centerLabel,
    this.showLegend = true,
    this.showTooltip = true,
    this.valueFormatter,
    this.animate = true,
    this.semanticLabel,
  });

  final List<RubberChartSlice> slices;

  /// Cut a hole in the middle.
  final bool donut;

  /// Hole radius as a fraction of the outer radius.
  final double innerRadius;

  /// Diameter of the chart (without the legend).
  final double size;

  /// Widget in the hole. Defaults to the total plus [centerLabel].
  final Widget? center;

  /// Caption under the total in the hole (e.g. "Visitors").
  final String? centerLabel;
  final bool showLegend;
  final bool showTooltip;
  final RubberChartFormatter? valueFormatter;
  final bool animate;
  final String? semanticLabel;

  @override
  State<RubberPieChart> createState() => _RubberPieChartState();
}

// ================================================================ shared

enum _ChartKind { bar, line, area }

String _formatNumber(double v) {
  if (v.isNaN || v.isInfinite) return '-';
  final whole = (v - v.roundToDouble()).abs() < 1e-9;
  final s = whole ? v.abs().round().toString() : v.abs().toStringAsFixed(1);
  final parts = s.split('.');
  final digits = parts[0];
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
    b.write(digits[i]);
  }
  if (parts.length > 1) b.write('.${parts[1]}');
  return '${v < 0 ? '-' : ''}$b';
}

double _elastic(double t) => t >= 1
    ? 1
    : (t <= 0 ? 0 : 1 - math.exp(-5 * t) * math.cos(10 * t) * (1 - t));

/// Round axis maximum and step for [max] split in about [count] steps.
({double top, double step}) _niceScale(double max, int count) {
  if (max <= 0) return (top: 1, step: 0.25);
  final raw = max / count;
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final f = raw / mag;
  final nice = f <= 1
      ? 1.0
      : (f <= 2 ? 2.0 : (f <= 2.5 ? 2.5 : (f <= 5 ? 5.0 : 10.0)));
  final step = nice * mag;
  return (top: (max / step).ceil() * step, step: step);
}

List<double> _stops(int n) => [
  for (var i = 0; i < n; i++) n == 1 ? 0.0 : i / (n - 1),
];

double _shineOf(RubberFinish f) => switch (f) {
  RubberFinish.glossy => 1.0,
  RubberFinish.satin => 0.45,
  RubberFinish.matte => 0.0,
};

/// Springs (one per category / slice) that bulge towards 1 when hovered.
class _HoverSprings extends ChangeNotifier {
  _HoverSprings(TickerProvider vsync) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  List<double> x = const [];
  List<double> _v = const [];
  int? target;
  bool reduceMotion = false;

  double operator [](int i) => i < x.length ? x[i] : 0;

  void resize(int n) {
    if (x.length == n) return;
    x = List<double>.filled(n, 0);
    _v = List<double>.filled(n, 0);
  }

  void hover(int? index) {
    if (index == target) return;
    target = index;
    if (reduceMotion) {
      for (var i = 0; i < x.length; i++) {
        x[i] = i == index ? 1 : 0;
        _v[i] = 0;
      }
      notifyListeners();
      return;
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    dt = math.min(dt, 1 / 30);
    const k = 420.0;
    final c = 2 * math.sqrt(k) * 0.3;
    final steps = (dt * 240).ceil();
    final h = dt / steps;
    var active = false;
    for (var i = 0; i < x.length; i++) {
      final goal = i == target ? 1.0 : 0.0;
      for (var s = 0; s < steps; s++) {
        _v[i] += (-k * (x[i] - goal) - c * _v[i]) * h;
        x[i] += _v[i] * h;
      }
      if ((x[i] - goal).abs() < 0.002 && _v[i].abs() < 0.02) {
        x[i] = goal;
        _v[i] = 0;
      } else {
        active = true;
      }
    }
    notifyListeners();
    if (!active) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

/// Small rubber tooltip with a title and rows of "swatch name value".
class _ChartTooltip extends StatelessWidget {
  const _ChartTooltip({this.title, required this.rows});

  final String? title;
  final List<(String, RubberColor, String)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final base = theme.textStyle.copyWith(fontSize: 12.5, height: 1.25);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => RubberFade(
        opacity: (v * 3).clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.7 + 0.3 * v, child: child),
      ),
      child: RubberBody(
        color: theme.surface,
        interactive: false,
        elevation: 1.6,
        borderRadius: 10,
        texture: RubberTexture.none,
        padding: const EdgeInsets.fromLTRB(10, 7, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null)
              Text(
                title!,
                style: base.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.foreground,
                ),
              ),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(
                      size: const Size.square(10),
                      painter: _SwatchPainter(
                        r.$2,
                        theme.glow,
                        _shineOf(theme.finish),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      r.$1,
                      style: base.copyWith(color: theme.mutedForeground),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      r.$3,
                      style: base.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.foreground,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Positions the tooltip next to an anchor point, flipping when needed.
class _TooltipLayout extends SingleChildLayoutDelegate {
  _TooltipLayout(this.anchor);

  final Offset anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var x = anchor.dx + 14;
    if (x + childSize.width > size.width - 2) {
      x = anchor.dx - 14 - childSize.width;
    }
    x = x.clamp(2.0, math.max(2.0, size.width - childSize.width - 2));
    final y = (anchor.dy - childSize.height / 2)
        .clamp(0.0, math.max(0.0, size.height - childSize.height))
        .toDouble();
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_TooltipLayout oldDelegate) =>
      oldDelegate.anchor != anchor;
}

Widget _floatingTooltip(Offset anchor, Widget tooltip) => Positioned.fill(
  child: IgnorePointer(
    child: TweenAnimationBuilder<Offset>(
      tween: Tween<Offset>(end: anchor),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (context, a, child) =>
          CustomSingleChildLayout(delegate: _TooltipLayout(a), child: child),
      child: tooltip,
    ),
  ),
);

/// Rubber swatches and names.
class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.entries});

  final List<(String, RubberColor)> entries;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 8,
      children: [
        for (final e in entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                size: const Size.square(12),
                painter: _SwatchPainter(
                  e.$2,
                  theme.glow,
                  _shineOf(theme.finish),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                e.$1,
                style: theme.typography.small.copyWith(
                  color: theme.mutedForeground,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.color, this.dark, this.shine);

  final RubberColor color;
  final bool dark;
  final double shine;

  @override
  void paint(Canvas canvas, Size size) {
    _paintRubber(
      canvas,
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(size.shortestSide * 0.3),
      ),
      color,
      dark: dark,
      shine: shine,
      elevation: 0.5,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) =>
      old.color != color || old.dark != dark || old.shine != shine;
}

/// Paints a small piece of glossy rubber (dot, swatch) cheaply.
void _paintRubber(
  Canvas canvas,
  RRect rr,
  RubberColor color, {
  required bool dark,
  double shine = 1,
  double opacity = 1,
  double elevation = 1,
}) {
  final rect = rr.outerRect;
  if (rect.width < 1 || rect.height < 1 || opacity <= 0.01) return;
  final a = opacity.clamp(0.0, 1.0);
  final side = rect.shortestSide;
  const white = Color(0xFFFFFFFF);
  if (elevation > 0) {
    if (dark) {
      canvas.drawRRect(
        rr,
        Paint()
          ..color = color.colors.first.withValues(
            alpha: 0.3 * a * math.min(1.0, elevation),
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + 2 * elevation),
      );
    }
    canvas.drawRRect(
      rr.shift(Offset(0, 1 + 1.5 * elevation)),
      Paint()
        ..color = color.deep.withValues(alpha: (dark ? 0.5 : 0.28) * a)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.5 + 1.5 * elevation),
    );
  }
  final colors = [
    for (final c in color.colors) c.withValues(alpha: c.a * color.opacity * a),
  ];
  canvas.drawRRect(
    rr,
    Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        colors,
        _stops(colors.length),
      ),
  );
  canvas.save();
  canvas.clipRRect(rr);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.linear(
        rect.topCenter,
        rect.bottomCenter,
        [
          const Color(0x00000000),
          color.deep.withValues(alpha: (dark ? 0.32 : 0.2) * a),
        ],
        const [0.45, 1.0],
      ),
  );
  canvas.restore();
  final lip = (side * 0.09).clamp(1.0, 4.0);
  canvas.drawRRect(
    rr.deflate(lip / 2),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = lip
      ..color = color.rim.withValues(
        alpha: (dark ? 0.16 : 0.3) * a * (0.4 + 0.6 * shine),
      ),
  );
  if (shine > 0) {
    canvas.drawRRect(
      rr.deflate(lip * 0.9),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, lip * 0.75)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.7)
        ..shader = ui.Gradient.radial(
          rect.topLeft + Offset(rect.width * 0.2, rect.height * 0.2),
          math.max(side * 0.8, 6),
          [
            white.withValues(alpha: (dark ? 0.6 : 0.9) * a * shine),
            white.withValues(alpha: 0),
          ],
        ),
    );
    canvas.drawCircle(
      rect.topLeft + Offset(side * 0.3, side * 0.3),
      (side * 0.07).clamp(0.8, 2.6),
      Paint()..color = white.withValues(alpha: 0.85 * a * shine),
    );
  }
  canvas.drawRRect(
    rr,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.deep.withValues(alpha: (dark ? 0.45 : 0.2) * a),
  );
}

/// Draws a subtle groove (shade + light line) across [from] -> [to].
void _groove(
  Canvas canvas,
  Offset from,
  Offset to,
  Color shade,
  Color light, {
  double strength = 1,
}) {
  final horizontal = (to.dy - from.dy).abs() < (to.dx - from.dx).abs();
  final shift = horizontal ? const Offset(0, 1.1) : const Offset(1.1, 0);
  canvas.drawLine(
    from,
    to,
    Paint()
      ..strokeWidth = 1.2
      ..color = shade.withValues(alpha: shade.a * strength),
  );
  canvas.drawLine(
    from + shift,
    to + shift,
    Paint()
      ..strokeWidth = 1
      ..color = light.withValues(alpha: light.a * strength),
  );
}

// ============================================================ cartesian

class _CartesianChart extends StatefulWidget {
  const _CartesianChart({
    required this.kind,
    required this.labels,
    required this.series,
    required this.stacked,
    required this.height,
    required this.maxBarWidth,
    required this.showGrid,
    required this.showYAxis,
    required this.showLegend,
    required this.showTooltip,
    required this.valueFormatter,
    required this.labelFormatter,
    required this.animate,
    required this.semanticLabel,
    required this.curved,
    required this.showDots,
  });

  final _ChartKind kind;
  final List<String> labels;
  final List<RubberChartSeries> series;
  final bool stacked;
  final double height;
  final double maxBarWidth;
  final bool showGrid;
  final bool showYAxis;
  final bool showLegend;
  final bool showTooltip;
  final RubberChartFormatter? valueFormatter;
  final String Function(String label)? labelFormatter;
  final bool animate;
  final String? semanticLabel;
  final bool curved;
  final bool showDots;

  @override
  State<_CartesianChart> createState() => _CartesianChartState();
}

/// Geometry shared by the painter, the axis labels and hit testing.
class _Geometry {
  _Geometry({
    required this.kind,
    required this.plot,
    required this.n,
    required this.top,
    required this.step,
  });

  final _ChartKind kind;
  final Rect plot;
  final int n;
  final double top;
  final double step;

  static const double lineInset = 14;

  double get band => n == 0 ? plot.width : plot.width / n;

  double x(int i) {
    if (kind == _ChartKind.bar) return plot.left + band * (i + 0.5);
    if (n <= 1) return plot.center.dx;
    return plot.left + lineInset + i * (plot.width - 2 * lineInset) / (n - 1);
  }

  double y(double v) => plot.bottom - (v / top).clamp(-0.2, 1.6) * plot.height;

  int? indexAt(Offset p) {
    if (n == 0 ||
        p.dx < plot.left - 8 ||
        p.dx > plot.right + 8 ||
        p.dy < plot.top - 12 ||
        p.dy > plot.bottom + 28) {
      return null;
    }
    if (kind == _ChartKind.bar) {
      return ((p.dx - plot.left) / band).floor().clamp(0, n - 1);
    }
    if (n == 1) return 0;
    final stepX = (plot.width - 2 * lineInset) / (n - 1);
    return ((p.dx - plot.left - lineInset) / stepX).round().clamp(0, n - 1);
  }
}

class _CartesianChartState extends State<_CartesianChart>
    with TickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  late final _HoverSprings _hover = _HoverSprings(this);
  int? _hovered;
  bool _started = false;

  int get _n => widget.labels.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _hover.reduceMotion = reduce;
    if (!_started) {
      _started = true;
      if (widget.animate && !reduce) {
        _grow.forward();
      } else {
        _grow.value = 1;
      }
    }
  }

  @override
  void didUpdateWidget(_CartesianChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameData(oldWidget)) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (widget.animate && !reduce) {
        _grow.forward(from: 0);
      } else {
        _grow.value = 1;
      }
      if (_hovered != null && _hovered! >= _n) _setHover(null);
    }
  }

  bool _sameData(_CartesianChart old) {
    if (old.labels.length != widget.labels.length ||
        old.series.length != widget.series.length) {
      return false;
    }
    for (var i = 0; i < widget.labels.length; i++) {
      if (old.labels[i] != widget.labels[i]) return false;
    }
    for (var s = 0; s < widget.series.length; s++) {
      final a = old.series[s].values, b = widget.series[s].values;
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (a[i] != b[i]) return false;
      }
    }
    return old.stacked == widget.stacked;
  }

  @override
  void dispose() {
    _grow.dispose();
    _hover.dispose();
    super.dispose();
  }

  void _setHover(int? i) {
    if (i == _hovered) return;
    setState(() => _hovered = i);
    _hover.hover(i);
  }

  RubberColor _colorOf(int s) {
    final theme = RubberTheme.of(context);
    // The first series wears the theme's own rubber; the rest cycle the palette.
    return theme.resolve(
      widget.series[s].color ??
          (s == 0
              ? theme.primary
              : RubberColor.palette[s % RubberColor.palette.length]),
    );
  }

  double _value(int s, int i) {
    final v = widget.series[s].values;
    return i < v.length ? v[i] : 0;
  }

  String _fmt(double v) => widget.valueFormatter?.call(v) ?? _formatNumber(v);

  /// Value at the top of category [i] (stack total or largest value).
  double _peak(int i) {
    var sum = 0.0, max = 0.0;
    for (var s = 0; s < widget.series.length; s++) {
      final v = _value(s, i);
      sum += math.max(0, v);
      max = math.max(max, v);
    }
    return widget.stacked ? sum : max;
  }

  String _summary() {
    final kind = switch (widget.kind) {
      _ChartKind.bar => 'Bar chart',
      _ChartKind.line => 'Line chart',
      _ChartKind.area => 'Area chart',
    };
    final b = StringBuffer(
      '$kind of ${widget.series.map((s) => s.name).join(', ')}. ',
    );
    for (var i = 0; i < _n; i++) {
      b.write('${widget.labels[i]}: ');
      b.write(
        [
          for (var s = 0; s < widget.series.length; s++)
            '${widget.series[s].name} ${_fmt(_value(s, i))}',
        ].join(', '),
      );
      b.write(i == _n - 1 ? '.' : '; ');
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final muted = theme.typography.small.copyWith(
      color: theme.mutedForeground,
      fontWeight: FontWeight.w500,
      fontSize: 11.5,
    );
    final chart = LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 480.0;
        final h = widget.height;
        var maxV = 0.0;
        for (var i = 0; i < _n; i++) {
          maxV = math.max(maxV, _peak(i));
        }
        final scale = _niceScale(maxV, 4);
        final left = widget.showYAxis ? 46.0 : 6.0;
        final geo = _Geometry(
          kind: widget.kind,
          plot: Rect.fromLTRB(left, 10, w - 8, h - 26),
          n: _n,
          top: scale.top,
          step: scale.step,
        );
        _hover.resize(_n);

        final children = <Widget>[
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _CartesianPainter(
                  geo: geo,
                  grow: _grow,
                  hover: _hover,
                  kind: widget.kind,
                  values: [
                    for (var s = 0; s < widget.series.length; s++)
                      [for (var i = 0; i < _n; i++) _value(s, i)],
                  ],
                  colors: [
                    for (var s = 0; s < widget.series.length; s++) _colorOf(s),
                  ],
                  stacked: widget.stacked,
                  maxBarWidth: widget.maxBarWidth,
                  showGrid: widget.showGrid,
                  curved: widget.curved,
                  showDots: widget.showDots,
                  dark: theme.glow,
                  shine: _shineOf(theme.finish),
                  glitter: theme.texture != RubberTexture.none,
                  shade: theme.glow
                      ? const Color(0x99000000)
                      : theme.surface.deep.withValues(alpha: 0.16),
                  light: theme.glow
                      ? theme.surface.rim.withValues(alpha: 0.1)
                      : const Color(0xCCFFFFFF),
                  slot: theme.glow
                      ? const Color(0x14FFFFFF)
                      : theme.surface.deep.withValues(alpha: 0.06),
                  background: theme.background,
                ),
              ),
            ),
          ),
        ];

        if (widget.showYAxis) {
          for (
            var v = 0.0;
            v <= scale.top + scale.step * 0.01;
            v += scale.step
          ) {
            final y = geo.y(v);
            children.add(
              Positioned(
                left: 0,
                width: left - 10,
                top: y - 8,
                height: 16,
                child: Text(
                  _fmt(v),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  style: muted,
                ),
              ),
            );
          }
        }

        final labelSpace = widget.kind == _ChartKind.bar
            ? geo.band
            : (_n <= 1
                  ? geo.plot.width
                  : (geo.plot.width - 2 * _Geometry.lineInset) / (_n - 1));
        final every = math.max(1, (34 / math.max(1, labelSpace)).ceil());
        for (var i = 0; i < _n; i += every) {
          final x = geo.x(i);
          final span = labelSpace * every;
          children.add(
            Positioned(
              left: x - span / 2,
              width: span,
              top: geo.plot.bottom + 7,
              height: 18,
              child: Text(
                widget.labelFormatter?.call(widget.labels[i]) ??
                    widget.labels[i],
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.clip,
                softWrap: false,
                style: muted,
              ),
            ),
          );
        }

        final hovered = _hovered;
        if (widget.showTooltip &&
            hovered != null &&
            hovered < _n &&
            widget.series.isNotEmpty) {
          final top = geo.y(_peak(hovered));
          children.add(
            _floatingTooltip(
              Offset(
                geo.x(hovered) +
                    (widget.kind == _ChartKind.bar ? geo.band * 0.3 : 4),
                math.max(geo.plot.top + 20, top),
              ),
              _ChartTooltip(
                title: widget.labels[hovered],
                rows: [
                  for (var s = 0; s < widget.series.length; s++)
                    (
                      widget.series[s].name,
                      _colorOf(s),
                      _fmt(_value(s, hovered)),
                    ),
                ],
              ),
            ),
          );
        }

        return MouseRegion(
          onHover: (e) => _setHover(geo.indexAt(e.localPosition)),
          onExit: (_) => _setHover(null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _setHover(geo.indexAt(d.localPosition)),
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(clipBehavior: Clip.none, children: children),
            ),
          ),
        );
      },
    );

    return Semantics(
      container: true,
      label: widget.semanticLabel ?? _summary(),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            chart,
            if (widget.showLegend && widget.series.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ChartLegend(
                entries: [
                  for (var s = 0; s < widget.series.length; s++)
                    (widget.series[s].name, _colorOf(s)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CartesianPainter extends CustomPainter {
  _CartesianPainter({
    required this.geo,
    required this.grow,
    required this.hover,
    required this.kind,
    required this.values,
    required this.colors,
    required this.stacked,
    required this.maxBarWidth,
    required this.showGrid,
    required this.curved,
    required this.showDots,
    required this.dark,
    required this.shine,
    required this.glitter,
    required this.shade,
    required this.light,
    required this.slot,
    required this.background,
  }) : super(repaint: Listenable.merge([grow, hover]));

  final _Geometry geo;
  final Animation<double> grow;
  final _HoverSprings hover;
  final _ChartKind kind;
  final List<List<double>> values;
  final List<RubberColor> colors;
  final bool stacked;
  final double maxBarWidth;
  final bool showGrid;
  final bool curved;
  final bool showDots;
  final bool dark;
  final double shine;
  final bool glitter;
  final Color shade, light, slot, background;

  int get _n => geo.n;

  /// Elastic growth of category [i] (a wave from left to right).
  double _growAt(int i, [int s = 0]) {
    final g = grow.value;
    if (g >= 1) return 1;
    final delay = (_n <= 1 ? 0.0 : i / (_n - 1)) * 0.3 + s * 0.04;
    return _elastic(((g - delay) / 0.66).clamp(0.0, 1.0));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = geo.plot;
    if (showGrid) {
      for (var v = geo.step; v <= geo.top + geo.step * 0.01; v += geo.step) {
        final y = geo.y(v);
        _groove(
          canvas,
          Offset(plot.left, y),
          Offset(plot.right, y),
          shade,
          light,
          strength: 0.75,
        );
      }
    }
    _groove(
      canvas,
      Offset(plot.left, plot.bottom),
      Offset(plot.right, plot.bottom),
      shade,
      light,
      strength: 1.2,
    );
    if (_n == 0 || values.isEmpty) return;
    switch (kind) {
      case _ChartKind.bar:
        _paintBars(canvas);
      case _ChartKind.line:
      case _ChartKind.area:
        _paintLines(canvas);
    }
  }

  // ------------------------------------------------------------ bars

  void _paintBars(Canvas canvas) {
    final plot = geo.plot;
    final m = values.length;
    final band = geo.band;
    for (var i = 0; i < _n; i++) {
      final h = hover[i];
      if (h > 0.01) {
        final slotW = band * 0.92;
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            geo.x(i) - slotW / 2,
            plot.top - 4,
            slotW,
            plot.height + 4,
          ),
          const Radius.circular(10),
        );
        canvas.drawRRect(
          r,
          Paint()..color = slot.withValues(alpha: slot.a * h.clamp(0.0, 1.0)),
        );
      }
    }
    for (var i = 0; i < _n; i++) {
      final h = hover[i];
      final cx = geo.x(i);
      if (stacked) {
        final bw = math.min(maxBarWidth * 1.2, band * 0.62) * (1 + 0.16 * h);
        final e = _growAt(i);
        var base = 0.0;
        var topIndex = -1;
        for (var s = 0; s < m; s++) {
          if (values[s][i] > 0) topIndex = s;
        }
        for (var s = 0; s < m; s++) {
          final v = math.max(0.0, values[s][i]);
          if (v <= 0) continue;
          final y0 = geo.y(base * e),
              y1 = geo.y((base + v) * e * (1 + 0.035 * h));
          base += v;
          final rect = Rect.fromLTRB(cx - bw / 2, y1, cx + bw / 2, y0);
          _paintBar(
            canvas,
            rect,
            colors[s],
            i * 31 + s * 7,
            roundTop: s == topIndex,
            roundBottom: s == 0,
          );
        }
      } else {
        const gap = 4.0;
        final groupW = band * 0.74;
        final bw0 = math.max(
          2.0,
          math.min(maxBarWidth, (groupW - gap * (m - 1)) / m),
        );
        final total = bw0 * m + gap * (m - 1);
        for (var s = 0; s < m; s++) {
          final v = values[s][i];
          final e = _growAt(i, s);
          final bcx = cx - total / 2 + bw0 * (s + 0.5) + gap * s;
          final bw = bw0 * (1 + 0.16 * h);
          final y1 = geo.y(v * e * (1 + 0.035 * h));
          final rect = Rect.fromLTRB(
            bcx - bw / 2,
            math.min(y1, plot.bottom),
            bcx + bw / 2,
            math.max(y1, plot.bottom),
          );
          _paintBar(
            canvas,
            rect,
            colors[s],
            i * 31 + s * 7,
            roundTop: true,
            roundBottom: true,
          );
        }
      }
    }
  }

  /// A glossy rubber column: shadow, holographic body, cylinder shading,
  /// lip, a vertical highlight streak, a glint and a sprinkle of glitter.
  void _paintBar(
    Canvas canvas,
    Rect rect,
    RubberColor color,
    int seed, {
    required bool roundTop,
    required bool roundBottom,
  }) {
    if (rect.height < 0.5 || rect.width < 1) return;
    const white = Color(0xFFFFFFFF);
    final w = rect.width;
    final r = math.min(w / 2, math.min(9.0, rect.height));
    final rb = roundBottom ? math.min(3.0, rect.height / 2) : 0.0;
    final rr = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(roundTop ? r : 0),
      topRight: Radius.circular(roundTop ? r : 0),
      bottomLeft: Radius.circular(rb),
      bottomRight: Radius.circular(rb),
    );
    if (dark) {
      canvas.drawRRect(
        rr,
        Paint()
          ..color = color.colors.first.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
    }
    canvas.drawRRect(
      rr.shift(const Offset(0, 3)),
      Paint()
        ..color = color.deep.withValues(alpha: dark ? 0.45 : 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    final cs = [
      for (final c in color.colors) c.withValues(alpha: c.a * color.opacity),
    ];
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.topLeft + Offset(w * 0.8, 160),
          cs,
          _stops(cs.length),
          TileMode.mirror,
        ),
    );
    canvas.save();
    canvas.clipRRect(rr);
    // Cylinder shading: lit on the left, shaded on the right.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.centerLeft,
          rect.centerRight,
          [
            color.rim.withValues(alpha: dark ? 0.16 : 0.3),
            color.rim.withValues(alpha: 0),
            color.deep.withValues(alpha: dark ? 0.3 : 0.2),
          ],
          const [0.0, 0.45, 1.0],
        ),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            const Color(0x00000000),
            color.deep.withValues(alpha: dark ? 0.25 : 0.14),
          ],
          const [0.5, 1.0],
        ),
    );
    if (glitter && rect.height > 8) {
      final rnd = math.Random(seed);
      final count = (rect.width * rect.height / 260).clamp(0, 26).round();
      final p = Paint();
      for (var k = 0; k < count; k++) {
        final o = Offset(
          rect.left + rnd.nextDouble() * w,
          rect.top + rnd.nextDouble() * rect.height,
        );
        p.color = (rnd.nextBool() ? color.glitter : color.rim).withValues(
          alpha: 0.35 + 0.5 * rnd.nextDouble(),
        );
        canvas.drawCircle(o, 0.5 + rnd.nextDouble() * 0.8, p);
      }
    }
    canvas.restore();
    final lip = (w * 0.09).clamp(1.2, 3.5);
    canvas.drawRRect(
      rr.deflate(lip / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lip
        ..color = color.rim.withValues(
          alpha: (dark ? 0.16 : 0.28) * (0.4 + 0.6 * shine),
        ),
    );
    if (shine > 0 && rect.height > 10) {
      final sx = rect.left + math.max(lip + 1.5, w * 0.2);
      final top = rect.top + (roundTop ? r * 0.9 : 3);
      final bottom = rect.top + rect.height * 0.72;
      if (bottom > top + 2) {
        canvas.drawLine(
          Offset(sx, top),
          Offset(sx, bottom),
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = (w * 0.11).clamp(1.4, 4.0)
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              shine < 0.9 ? 2 : 0.8,
            )
            ..shader = ui.Gradient.linear(Offset(sx, top), Offset(sx, bottom), [
              white.withValues(alpha: (dark ? 0.6 : 0.85) * shine),
              white.withValues(alpha: 0),
            ]),
        );
      }
      if (roundTop) {
        canvas.drawCircle(
          Offset(
            rect.left + w * 0.38,
            rect.top + math.min(r * 0.55, rect.height / 2),
          ),
          (w * 0.07).clamp(1.0, 2.6),
          Paint()..color = white.withValues(alpha: 0.9 * shine),
        );
      }
    }
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.deep.withValues(alpha: dark ? 0.45 : 0.18),
    );
  }

  // ----------------------------------------------------------- lines

  Path _path(List<Offset> p) {
    final path = Path();
    if (p.isEmpty) return path;
    path.moveTo(p.first.dx, p.first.dy);
    if (!curved || p.length < 3) {
      for (var i = 1; i < p.length; i++) {
        path.lineTo(p[i].dx, p[i].dy);
      }
      return path;
    }
    // Monotone cubic interpolation (Fritsch-Carlson): smooth, no overshoot.
    final n = p.length;
    final d = [
      for (var i = 0; i < n - 1; i++)
        (p[i + 1].dy - p[i].dy) / math.max(1e-6, p[i + 1].dx - p[i].dx),
    ];
    final t = List<double>.filled(n, 0);
    t[0] = d[0];
    t[n - 1] = d[n - 2];
    for (var i = 1; i < n - 1; i++) {
      t[i] = d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2;
    }
    for (var i = 0; i < n - 1; i++) {
      if (d[i].abs() < 1e-9) {
        t[i] = 0;
        t[i + 1] = 0;
        continue;
      }
      final a = t[i] / d[i], b = t[i + 1] / d[i];
      final s = a * a + b * b;
      if (s > 9) {
        final tau = 3 / math.sqrt(s);
        t[i] = tau * a * d[i];
        t[i + 1] = tau * b * d[i];
      }
    }
    for (var i = 0; i < n - 1; i++) {
      final dx = (p[i + 1].dx - p[i].dx) / 3;
      path.cubicTo(
        p[i].dx + dx,
        p[i].dy + t[i] * dx,
        p[i + 1].dx - dx,
        p[i + 1].dy - t[i + 1] * dx,
        p[i + 1].dx,
        p[i + 1].dy,
      );
    }
    return path;
  }

  void _paintLines(Canvas canvas) {
    final plot = geo.plot;
    final m = values.length;
    // Points (stacked areas pile up).
    final pts = <List<Offset>>[];
    final base = List<double>.filled(_n, 0);
    final pile = stacked && kind == _ChartKind.area;
    for (var s = 0; s < m; s++) {
      final row = <Offset>[];
      for (var i = 0; i < _n; i++) {
        final e = _growAt(i, s);
        final v = values[s][i] + (pile ? base[i] : 0);
        if (pile) base[i] = v;
        row.add(Offset(geo.x(i), geo.y(v * e)));
      }
      pts.add(row);
    }

    // Hover cursor groove.
    for (var i = 0; i < _n; i++) {
      final h = hover[i];
      if (h > 0.01) {
        final x = geo.x(i);
        _groove(
          canvas,
          Offset(x, plot.top),
          Offset(x, plot.bottom),
          shade,
          light,
          strength: h.clamp(0.0, 1.0) * 1.3,
        );
      }
    }

    if (kind == _ChartKind.area) {
      for (var s = m - 1; s >= 0; s--) {
        final line = _path(pts[s]);
        final fill = Path()..addPath(line, Offset.zero);
        if (pile && s > 0) {
          final lower = _path(pts[s - 1].reversed.toList());
          fill.lineTo(pts[s - 1].last.dx, pts[s - 1].last.dy);
          fill.extendWithPath(lower, Offset.zero);
        } else {
          fill
            ..lineTo(pts[s].last.dx, plot.bottom)
            ..lineTo(pts[s].first.dx, plot.bottom);
        }
        fill.close();
        _paintAreaFill(canvas, fill, colors[s]);
      }
    }

    for (var s = 0; s < m; s++) {
      _paintGlossyLine(
        canvas,
        _path(pts[s]),
        colors[s],
        kind == _ChartKind.area ? 3.2 : 4.2,
      );
    }

    for (var s = 0; s < m; s++) {
      for (var i = 0; i < _n; i++) {
        final h = hover[i];
        if (!showDots && h < 0.02) continue;
        final scale = showDots ? 1 + 0.65 * h : h * 1.5;
        final r = 4.6 * scale;
        if (r < 0.6) continue;
        final c = pts[s][i];
        canvas.drawCircle(
          c,
          r + 1.6,
          Paint()..color = background.withValues(alpha: 0.9),
        );
        _paintRubber(
          canvas,
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: c, radius: r),
            Radius.circular(r),
          ),
          colors[s],
          dark: dark,
          shine: shine,
          elevation: 0.6 + 0.6 * h,
        );
      }
    }
  }

  void _paintGlossyLine(
    Canvas canvas,
    Path path,
    RubberColor color,
    double width,
  ) {
    final plot = geo.plot;
    Paint stroke(double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (dark) {
      canvas.drawPath(
        path,
        stroke(width + 4)
          ..color = color.colors.first.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawPath(
      path.shift(const Offset(0, 3)),
      stroke(width + 1)
        ..color = color.deep.withValues(alpha: dark ? 0.5 : 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawPath(
      path,
      stroke(width + 1.6)
        ..color = color.deep.withValues(alpha: dark ? 0.5 : 0.3),
    );
    final cs = [for (final c in color.colors) c.withValues(alpha: 1)];
    canvas.drawPath(
      path,
      stroke(width)
        ..shader = ui.Gradient.linear(
          plot.centerLeft,
          plot.centerLeft + Offset(math.max(120, plot.width / 2), 0),
          cs,
          _stops(cs.length),
          TileMode.mirror,
        ),
    );
    if (shine > 0) {
      canvas.drawPath(
        path.shift(Offset(0, -width * 0.22)),
        stroke(math.max(1.0, width * 0.32))
          ..color = const Color(0xFFFFFFFF)
              .withValues(alpha: (dark ? 0.5 : 0.8) * shine)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
      );
    }
  }

  void _paintAreaFill(Canvas canvas, Path fill, RubberColor color) {
    final plot = geo.plot;
    final bounds = plot.inflate(20);
    canvas.saveLayer(bounds, Paint());
    final cs = [
      for (final c in color.colors) c.withValues(alpha: dark ? 0.5 : 0.62),
    ];
    canvas.drawPath(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(
          plot.topLeft,
          plot.topLeft +
              Offset(math.max(140, plot.width * 0.55), plot.height * 0.4),
          cs,
          _stops(cs.length),
          TileMode.mirror,
        ),
    );
    // Holographic sheen bands.
    canvas.drawPath(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(
          plot.topLeft,
          plot.topLeft + Offset(plot.width * 0.22, plot.height),
          [
            const Color(0x00FFFFFF),
            const Color(0xFFFFFFFF).withValues(alpha: dark ? 0.08 : 0.22),
            const Color(0x00FFFFFF),
          ],
          const [0.0, 0.5, 1.0],
          TileMode.mirror,
        ),
    );
    canvas.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(plot.topCenter, plot.bottomCenter, [
          const Color(0xFFFFFFFF),
          const Color(0x1FFFFFFF),
        ]),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CartesianPainter old) => true;
}

// ================================================================== pie

class _RubberPieChartState extends State<RubberPieChart>
    with TickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final _HoverSprings _hover = _HoverSprings(this);
  int? _hovered;
  Offset _pointer = Offset.zero;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _hover.reduceMotion = reduce;
    if (!_started) {
      _started = true;
      if (widget.animate && !reduce) {
        _grow.forward();
      } else {
        _grow.value = 1;
      }
    }
  }

  @override
  void didUpdateWidget(RubberPieChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    var same = oldWidget.slices.length == widget.slices.length;
    for (var i = 0; same && i < widget.slices.length; i++) {
      same = oldWidget.slices[i].value == widget.slices[i].value;
    }
    if (!same) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (widget.animate && !reduce) {
        _grow.forward(from: 0);
      } else {
        _grow.value = 1;
      }
      if (_hovered != null && _hovered! >= widget.slices.length) {
        _setHover(null, _pointer);
      }
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    _hover.dispose();
    super.dispose();
  }

  RubberColor _colorOf(int i) {
    final theme = RubberTheme.of(context);
    return theme.resolve(
      widget.slices[i].color ??
          (i == 0
              ? theme.primary
              : RubberColor.palette[i % RubberColor.palette.length]),
    );
  }

  String _fmt(double v) => widget.valueFormatter?.call(v) ?? _formatNumber(v);

  double get _total =>
      widget.slices.fold(0.0, (a, s) => a + math.max(0, s.value));

  void _setHover(int? i, Offset pointer) {
    if (i == _hovered && (i == null || (pointer - _pointer).distance < 6)) {
      return;
    }
    setState(() {
      _hovered = i;
      _pointer = pointer;
    });
    _hover.hover(i);
  }

  int? _hitTest(Offset p) {
    final total = _total;
    if (total <= 0) return null;
    final c = Offset(widget.size / 2, widget.size / 2);
    final outer = widget.size / 2 - 14;
    final d = p - c;
    final r = d.distance;
    if (r > outer + 12 ||
        (widget.donut && r < outer * widget.innerRadius * 0.92)) {
      return null;
    }
    var a = math.atan2(d.dy, d.dx) + math.pi / 2;
    if (a < 0) a += 2 * math.pi;
    var acc = 0.0;
    for (var i = 0; i < widget.slices.length; i++) {
      acc += math.max(0, widget.slices[i].value) / total * 2 * math.pi;
      if (a <= acc) return i;
    }
    return widget.slices.length - 1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final total = _total;
    _hover.resize(widget.slices.length);
    final s = widget.size;

    Widget? center = widget.center;
    if (center == null && widget.donut) {
      center = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _fmt(total),
            style: theme.typography.h3.copyWith(
              fontSize: (s * 0.12).clamp(16.0, 30.0),
              height: 1.1,
            ),
          ),
          if (widget.centerLabel != null)
            Text(
              widget.centerLabel!,
              style: theme.typography.small.copyWith(
                color: theme.mutedForeground,
              ),
            ),
        ],
      );
    }

    final hovered = _hovered;
    final chart = MouseRegion(
      onHover: (e) => _setHover(_hitTest(e.localPosition), e.localPosition),
      onExit: (_) => _setHover(null, _pointer),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _setHover(_hitTest(d.localPosition), d.localPosition),
        child: SizedBox.square(
          dimension: s,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _PiePainter(
                      grow: _grow,
                      hover: _hover,
                      values: [
                        for (final sl in widget.slices) math.max(0.0, sl.value),
                      ],
                      colors: [
                        for (var i = 0; i < widget.slices.length; i++)
                          _colorOf(i),
                      ],
                      donut: widget.donut,
                      innerRadius: widget.innerRadius,
                      dark: theme.glow,
                      shine: _shineOf(theme.finish),
                    ),
                  ),
                ),
              ),
              if (center != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Center(
                      child: SizedBox(
                        width: widget.donut
                            ? s * widget.innerRadius * 0.85
                            : s * 0.5,
                        child: FittedBox(fit: BoxFit.scaleDown, child: center),
                      ),
                    ),
                  ),
                ),
              if (widget.showTooltip &&
                  hovered != null &&
                  hovered < widget.slices.length)
                _floatingTooltip(
                  _pointer,
                  _ChartTooltip(
                    rows: [
                      (
                        widget.slices[hovered].label,
                        _colorOf(hovered),
                        _fmt(widget.slices[hovered].value),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    final summary =
        'Pie chart. ${[for (final sl in widget.slices) '${sl.label} ${_fmt(sl.value)}'].join(', ')}. Total ${_fmt(total)}.';

    return Semantics(
      container: true,
      label: widget.semanticLabel ?? summary,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            chart,
            if (widget.showLegend && widget.slices.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: math.max(s, 260),
                child: _ChartLegend(
                  entries: [
                    for (var i = 0; i < widget.slices.length; i++)
                      (widget.slices[i].label, _colorOf(i)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PiePainter extends CustomPainter {
  _PiePainter({
    required this.grow,
    required this.hover,
    required this.values,
    required this.colors,
    required this.donut,
    required this.innerRadius,
    required this.dark,
    required this.shine,
  }) : super(repaint: Listenable.merge([grow, hover]));

  final Animation<double> grow;
  final _HoverSprings hover;
  final List<double> values;
  final List<RubberColor> colors;
  final bool donut;
  final double innerRadius;
  final bool dark;
  final double shine;

  static Path _sector(Offset c, double r0, double r1, double a0, double sweep) {
    final p = Path();
    if (sweep <= 0 || r1 <= 0) return p;
    final sw = math.min(sweep, 2 * math.pi - 1e-4);
    p.arcTo(Rect.fromCircle(center: c, radius: r1), a0, sw, true);
    if (r0 > 0.5) {
      p.arcTo(Rect.fromCircle(center: c, radius: r0), a0 + sw, -sw, false);
    } else {
      p.lineTo(c.dx, c.dy);
    }
    p.close();
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, v) => a + v);
    if (total <= 0) return;
    final g = grow.value;
    final sweepScale =
        1 - math.pow(1 - (g / 0.8).clamp(0.0, 1.0), 3).toDouble();
    final pop = 0.55 + 0.45 * _elastic(g);
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2 - 14;
    const white = Color(0xFFFFFFFF);
    final many = values.where((v) => v > 0).length > 1;
    var start = -math.pi / 2;

    final paths = <Path>[];
    final centers = <Offset>[];
    final radii = <double>[];
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi * sweepScale;
      final h = hover[i];
      final mid = start + sweep / 2;
      final off = Offset(math.cos(mid), math.sin(mid)) * (10 * h);
      final r1 = outer * pop + 4 * h;
      final r0 = donut ? outer * innerRadius * pop : 0.0;
      final pad = many ? math.min(0.045, sweep * 0.3) : 0.0;
      paths.add(_sector(c + off, r0, r1, start + pad / 2, sweep - pad));
      centers.add(c + off);
      radii.add(r1);
      start += sweep;
    }

    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      final color = colors[i];
      if (dark) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.colors.first.withValues(alpha: 0.25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      canvas.drawPath(
        path.shift(const Offset(0, 4)),
        Paint()
          ..color = color.deep.withValues(alpha: dark ? 0.5 : 0.24)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }

    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      final color = colors[i];
      final cc = centers[i];
      final r1 = radii[i];
      final bounds = Rect.fromCircle(center: cc, radius: r1);
      final cs = [
        for (final k in color.colors) k.withValues(alpha: k.a * color.opacity),
      ];
      final body = Paint()
        ..shader = ui.Gradient.linear(
          bounds.topLeft,
          bounds.bottomRight,
          cs,
          _stops(cs.length),
        );
      canvas.drawPath(path, body);
      // Soft rounded corners: stroke the outline with the same rubber.
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..shader = body.shader,
      );
      canvas.save();
      canvas.clipPath(path);
      // Depth: darker towards the hole, lit towards the rim.
      canvas.drawCircle(
        cc,
        r1 + 2,
        Paint()
          ..shader = ui.Gradient.radial(
            cc,
            r1 + 2,
            [
              color.deep.withValues(alpha: dark ? 0.35 : 0.22),
              color.deep.withValues(alpha: 0),
              color.rim.withValues(alpha: dark ? 0.1 : 0.22),
            ],
            [
              donut ? innerRadius * 0.95 : 0.0,
              donut ? (innerRadius + 1) / 2 : 0.5,
              1.0,
            ],
          ),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = color.rim.withValues(
            alpha: (dark ? 0.14 : 0.3) * (0.4 + 0.6 * shine),
          ),
      );
      if (shine > 0) {
        // Highlight along the outer rim, strongest towards the top-left.
        canvas.drawCircle(
          cc,
          r1 - 4,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              shine < 0.9 ? 2 : 0.8,
            )
            ..shader = ui.Gradient.radial(
              cc + Offset(-r1 * 0.7, -r1 * 0.7),
              r1 * 1.3,
              [
                white.withValues(alpha: (dark ? 0.55 : 0.9) * shine),
                white.withValues(alpha: 0),
              ],
            ),
        );
      }
      canvas.restore();
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeJoin = StrokeJoin.round
          ..color = color.deep.withValues(alpha: dark ? 0.5 : 0.2),
      );
    }
  }

  @override
  bool shouldRepaint(_PiePainter old) => true;
}
