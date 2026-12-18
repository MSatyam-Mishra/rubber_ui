import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// Layout of one column of a [RubberTable].
@immutable
class RubberTableColumn {
  const RubberTableColumn({
    this.header,
    this.width,
    this.flex = 1,
    this.alignment = AlignmentDirectional.centerStart,
  });

  /// Header cell (usually a [Text]).
  final Widget? header;

  /// Fixed width. When null the column takes a [flex] share of the rest.
  final double? width;
  final int flex;

  /// Alignment of the cells in this column (e.g. end for amounts).
  final AlignmentGeometry alignment;
}

/// One body row of a [RubberTable].
@immutable
class RubberTableRow {
  const RubberTableRow({
    required this.cells,
    this.selected = false,
    this.onTap,
    this.semanticLabel,
  });

  /// One widget per column; cells are plain widgets.
  final List<Widget> cells;

  /// Tints the row with the primary rubber.
  final bool selected;

  /// Makes the row tappable (and focusable with the keyboard).
  final VoidCallback? onTap;
  final String? semanticLabel;
}

/// A table on a rubber card: a header row, body rows separated by embossed
/// grooves, an optional footer (totals) and caption.
///
/// One rubber blob highlights the hovered row and slides from row to row
/// like goo as the pointer moves (turn off with [hoverHighlight]). Selected
/// rows are tinted. Cells are plain widgets, so tables stay cheap.
class RubberTable extends StatefulWidget {
  const RubberTable({
    super.key,
    required this.columns,
    required this.rows,
    this.caption,
    this.footer,
    this.empty,
    this.striped = false,
    this.hoverHighlight = true,
    this.dense = false,
    this.minWidth,
    this.color,
    this.onHoverChanged,
  });

  final List<RubberTableColumn> columns;
  final List<RubberTableRow> rows;

  /// Muted text under the table ("A list of your recent invoices.").
  final Widget? caption;

  /// Footer cells, one per column (e.g. a total).
  final List<Widget>? footer;

  /// Shown instead of the body when [rows] is empty.
  final Widget? empty;

  /// Tint every other row.
  final bool striped;

  /// The sliding rubber blob behind the hovered row.
  final bool hoverHighlight;

  /// Less vertical padding in rows.
  final bool dense;

  /// Below this width the table scrolls horizontally.
  final double? minWidth;

  /// Rubber of the card. Defaults to the theme's surface.
  final RubberColor? color;

  /// Reports the index of the hovered row (null when none).
  final ValueChanged<int?>? onHoverChanged;

  @override
  State<RubberTable> createState() => _RubberTableState();
}

class _RubberTableState extends State<RubberTable> {
  final ValueNotifier<int?> _hovered = ValueNotifier(null);

  @override
  void initState() {
    super.initState();
    _hovered.addListener(_report);
  }

  void _report() => widget.onHoverChanged?.call(_hovered.value);

  @override
  void didUpdateWidget(RubberTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    final h = _hovered.value;
    if (h != null && h >= widget.rows.length) _hovered.value = null;
  }

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  Widget _cells(List<Widget> cells) {
    final cols = widget.columns;
    return Row(
      children: [
        for (var i = 0; i < cols.length; i++)
          _sized(
            cols[i],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Align(
                alignment: cols[i].alignment,
                child: i < cells.length ? cells[i] : const SizedBox.shrink(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _sized(RubberTableColumn col, Widget child) => col.width != null
      ? SizedBox(width: col.width, child: child)
      : Expanded(flex: col.flex, child: child);

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = theme.resolve(widget.color ?? theme.surface);
    final radius = theme.radius * 0.6;
    final vPad = widget.dense ? 7.0 : 11.0;
    final shade = theme.glow
        ? const Color(0x99000000)
        : color.deep.withValues(alpha: 0.18);
    final light = theme.glow
        ? color.rim.withValues(alpha: 0.1)
        : const Color(0xD9FFFFFF);

    final header = DefaultTextStyle.merge(
      style: theme.textStyle.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: theme.mutedForeground,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 4,
          vertical: widget.dense ? 8 : 10,
        ),
        child: _cells([
          for (final c in widget.columns) c.header ?? const SizedBox.shrink(),
        ]),
      ),
    );

    Widget body;
    if (widget.rows.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
        child: Center(
          child: DefaultTextStyle.merge(
            style: TextStyle(color: theme.mutedForeground),
            child: widget.empty ?? const Text('No rows.'),
          ),
        ),
      );
    } else {
      final children = <Widget>[];
      for (var i = 0; i < widget.rows.length; i++) {
        if (i > 0) children.add(_Groove(shade: shade, light: light));
        final row = widget.rows[i];
        final tint = !row.selected && widget.striped && i.isOdd
            ? theme.foreground.withValues(alpha: theme.glow ? 0.04 : 0.03)
            : null;
        children.add(
          RubberIndicatorTarget(
            id: i,
            child: _RowView(
              row: row,
              radius: radius,
              tint: tint,
              selectedColor: row.selected ? theme.primary : null,
              dark: theme.glow,
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: vPad),
              onHover: () => _hovered.value = i,
              onFocus: (v) {
                if (v) {
                  _hovered.value = i;
                } else if (_hovered.value == i) {
                  _hovered.value = null;
                }
              },
              child: _cells(row.cells),
            ),
          ),
        );
      }
      body = MouseRegion(
        onExit: (_) => _hovered.value = null,
        child: ValueListenableBuilder<int?>(
          valueListenable: _hovered,
          builder: (context, hovered, child) => RubberIndicator(
            active: widget.hoverHighlight ? hovered : null,
            color: theme.secondary,
            texture: RubberTexture.none,
            elevation: 0.35,
            surfaceOpacity: theme.glow ? 0.8 : 0.95,
            borderRadius: radius,
            stiffness: 380,
            child: child!,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      );
    }

    final footer = widget.footer;
    Widget table = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(container: true, header: true, child: header),
        _Groove(shade: shade, light: light, strong: true),
        body,
        if (footer != null) ...[
          _Groove(shade: shade, light: light, strong: true),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.foreground.withValues(
                alpha: theme.glow ? 0.05 : 0.035,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(radius),
              ),
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(fontWeight: FontWeight.w700),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: vPad),
                child: _cells(footer),
              ),
            ),
          ),
        ],
        if (widget.caption != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Center(
              child: DefaultTextStyle.merge(
                style: theme.typography.small.copyWith(
                  color: theme.mutedForeground,
                  fontWeight: FontWeight.w400,
                ),
                textAlign: TextAlign.center,
                child: widget.caption!,
              ),
            ),
          ),
      ],
    );

    table = RubberBody(
      color: color,
      padding: const EdgeInsets.all(6),
      squishiness: 0.25,
      child: DefaultTextStyle.merge(
        style: theme.textStyle.copyWith(fontSize: 14, color: theme.foreground),
        child: table,
      ),
    );

    final minWidth = widget.minWidth;
    if (minWidth == null) return table;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.maxWidth.isFinite ||
            constraints.maxWidth >= minWidth) {
          return table;
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(width: minWidth, child: table),
          ),
        );
      },
    );
  }
}

class _RowView extends StatefulWidget {
  const _RowView({
    required this.row,
    required this.radius,
    required this.tint,
    required this.selectedColor,
    required this.dark,
    required this.padding,
    required this.onHover,
    required this.onFocus,
    required this.child,
  });

  final RubberTableRow row;
  final double radius;
  final Color? tint;
  final RubberColor? selectedColor;
  final bool dark;
  final EdgeInsets padding;
  final VoidCallback onHover;
  final ValueChanged<bool> onFocus;
  final Widget child;

  @override
  State<_RowView> createState() => _RowViewState();
}

class _RowViewState extends State<_RowView> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final sel = widget.selectedColor;
    BoxDecoration? decoration;
    if (sel != null) {
      decoration = BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        gradient: LinearGradient(
          colors: [
            for (final c in sel.colors)
              c.withValues(alpha: widget.dark ? 0.2 : 0.3),
          ],
        ),
      );
    } else if (widget.tint != null) {
      decoration = BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        color: widget.tint,
      );
    }
    if (_focused) {
      decoration =
          (decoration ??
                  BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.radius),
                  ))
              .copyWith(border: Border.all(color: theme.focusRing, width: 2));
    }
    Widget row = Padding(padding: widget.padding, child: widget.child);
    if (decoration != null) {
      row = DecoratedBox(decoration: decoration, child: row);
    }
    final onTap = widget.row.onTap;
    return Semantics(
      container: true,
      selected: widget.row.selected,
      button: onTap != null,
      label: widget.row.semanticLabel,
      child: FocusableActionDetector(
        enabled: onTap != null,
        mouseCursor: onTap != null
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onShowFocusHighlight: (v) {
          setState(() => _focused = v);
          widget.onFocus(v);
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onTap?.call();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => widget.onHover(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: row,
          ),
        ),
      ),
    );
  }
}

/// An embossed groove between rows.
class _Groove extends StatelessWidget {
  const _Groove({
    required this.shade,
    required this.light,
    this.strong = false,
  });

  final Color shade;
  final Color light;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: CustomPaint(
        size: const Size(double.infinity, 2.5),
        painter: _GroovePainter(shade, light, strong),
      ),
    );
  }
}

class _GroovePainter extends CustomPainter {
  const _GroovePainter(this.shade, this.light, this.strong);

  final Color shade;
  final Color light;
  final bool strong;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2 - 0.5;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..strokeWidth = strong ? 1.5 : 1.1
        ..color = shade,
    );
    canvas.drawLine(
      Offset(0, y + 1.2),
      Offset(size.width, y + 1.2),
      Paint()
        ..strokeWidth = 1
        ..color = light,
    );
  }

  @override
  bool shouldRepaint(_GroovePainter old) =>
      old.shade != shade || old.light != light || old.strong != strong;
}
