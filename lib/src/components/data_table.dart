import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'button.dart';
import 'checkbox.dart';
import 'input.dart';
import 'popover.dart';
import 'table.dart';

/// Describes one data column of a [RubberDataTable].
@immutable
class RubberDataTableColumn<T> {
  const RubberDataTableColumn({
    required this.id,
    required this.label,
    required this.cell,
    this.sortValue,
    this.width,
    this.flex = 1,
    this.alignment = AlignmentDirectional.centerStart,
    this.hideable = true,
    this.initiallyVisible = true,
  });

  /// Unique id of the column (used for sorting and visibility).
  final String id;

  /// Header text (also used in the column visibility menu).
  final String label;

  /// Builds the cell for a row.
  final Widget Function(BuildContext context, T row) cell;

  /// Makes the column sortable: the value to compare rows by.
  final Comparable<Object?> Function(T row)? sortValue;

  /// Fixed width; otherwise the column takes a [flex] share.
  final double? width;
  final int flex;
  final AlignmentGeometry alignment;

  /// Listed in the "Columns" menu so it can be hidden.
  final bool hideable;
  final bool initiallyVisible;
}

/// An entry of the per-row actions menu of a [RubberDataTable].
@immutable
class RubberDataTableAction<T> {
  const RubberDataTableAction({
    required this.label,
    required this.onSelected,
    this.icon,
    this.destructive = false,
    this.separatorBefore = false,
  });

  final String label;
  final void Function(T row) onSelected;
  final RubberIcons? icon;

  /// Draw the entry in the destructive color.
  final bool destructive;

  /// Draw a groove above this entry.
  final bool separatorBefore;
}

/// A [RubberTable] with the usual data-grid tools: a filter field, sortable
/// columns (click a header: ascending / descending, the chevron flips on a
/// spring), row selection with a checkbox column (tri-state header), a
/// "Columns" menu to hide columns, Previous / Next pagination with an
/// "x of y row(s) selected" count, and a per-row actions menu.
class RubberDataTable<T> extends StatefulWidget {
  const RubberDataTable({
    super.key,
    required this.data,
    required this.columns,
    this.rowId,
    this.filterText,
    this.filterPlaceholder = 'Filter...',
    this.selectable = true,
    this.onSelectionChanged,
    this.actions,
    this.actionsLabel = 'Actions',
    this.pageSize = 10,
    this.showColumnToggle = true,
    this.emptyMessage = 'No results.',
    this.striped = false,
    this.initialSortColumn,
    this.initialSortAscending = true,
    this.minWidth,
  }) : assert(pageSize > 0);

  final List<T> data;
  final List<RubberDataTableColumn<T>> columns;

  /// Stable id of a row (defaults to the row itself).
  final Object Function(T row)? rowId;

  /// Text the filter field searches in (case-insensitive). Null hides the
  /// filter field.
  final String Function(T row)? filterText;
  final String filterPlaceholder;

  /// Show the checkbox column.
  final bool selectable;
  final ValueChanged<List<T>>? onSelectionChanged;

  /// Entries of the per-row "..." menu (null hides the column).
  final List<RubberDataTableAction<T>>? actions;

  /// Title of the actions menu.
  final String actionsLabel;

  /// Rows per page.
  final int pageSize;

  /// Show the "Columns" visibility menu.
  final bool showColumnToggle;
  final String emptyMessage;
  final bool striped;

  /// Column id to sort by at start.
  final String? initialSortColumn;
  final bool initialSortAscending;

  /// Below this width the table scrolls horizontally.
  final double? minWidth;

  @override
  State<RubberDataTable<T>> createState() => _RubberDataTableState<T>();
}

class _RubberDataTableState<T> extends State<RubberDataTable<T>> {
  final TextEditingController _filter = TextEditingController();
  final ValueNotifier<int> _columnsChanged = ValueNotifier(0);
  final Set<Object> _selected = {};
  late final Set<String> _hidden = {
    for (final c in widget.columns)
      if (!c.initiallyVisible) c.id,
  };
  late String? _sortId = widget.initialSortColumn;
  late bool _ascending = widget.initialSortAscending;
  int _page = 0;

  @override
  void dispose() {
    _filter.dispose();
    _columnsChanged.dispose();
    super.dispose();
  }

  Object _id(T row) => widget.rowId?.call(row) ?? row as Object;

  List<T> _filtered() {
    final query = _filter.text.trim().toLowerCase();
    final text = widget.filterText;
    var rows = query.isEmpty || text == null
        ? List<T>.of(widget.data)
        : [
            for (final r in widget.data)
              if (text(r).toLowerCase().contains(query)) r,
          ];
    RubberDataTableColumn<T>? sortBy;
    for (final c in widget.columns) {
      if (c.id == _sortId && c.sortValue != null) sortBy = c;
    }
    if (sortBy != null) {
      final keys = [for (final r in rows) sortBy.sortValue!(r)];
      final order = List<int>.generate(rows.length, (i) => i)
        ..sort((a, b) {
          final c = keys[a].compareTo(keys[b]);
          if (c != 0) return _ascending ? c : -c;
          return a - b;
        });
      rows = [for (final i in order) rows[i]];
    }
    return rows;
  }

  void _sort(String id) {
    setState(() {
      if (_sortId == id) {
        _ascending = !_ascending;
      } else {
        _sortId = id;
        _ascending = true;
      }
    });
  }

  void _notifySelection() {
    final cb = widget.onSelectionChanged;
    if (cb == null) return;
    cb([
      for (final r in widget.data)
        if (_selected.contains(_id(r))) r,
    ]);
  }

  void _toggleRow(T row) {
    setState(() {
      final id = _id(row);
      if (!_selected.remove(id)) _selected.add(id);
    });
    _notifySelection();
  }

  void _togglePage(List<T> rows, bool select) {
    setState(() {
      for (final r in rows) {
        if (select) {
          _selected.add(_id(r));
        } else {
          _selected.remove(_id(r));
        }
      }
    });
    _notifySelection();
  }

  void _toggleColumn(String id) {
    setState(() {
      if (!_hidden.remove(id)) _hidden.add(id);
    });
    _columnsChanged.value++;
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final filtered = _filtered();
    final pageCount = math.max(1, (filtered.length / widget.pageSize).ceil());
    final page = _page.clamp(0, pageCount - 1);
    final pageRows = filtered.sublist(
      page * widget.pageSize,
      math.min(filtered.length, (page + 1) * widget.pageSize),
    );
    final visible = [
      for (final c in widget.columns)
        if (!_hidden.contains(c.id)) c,
    ];
    final selectedOnPage = pageRows
        .where((r) => _selected.contains(_id(r)))
        .length;
    final bool? headerValue = pageRows.isEmpty || selectedOnPage == 0
        ? false
        : (selectedOnPage == pageRows.length ? true : null);
    final selectedCount = filtered
        .where((r) => _selected.contains(_id(r)))
        .length;
    final actions = widget.actions;

    final columns = <RubberTableColumn>[
      if (widget.selectable)
        RubberTableColumn(
          width: 44,
          header: RubberCheckbox(
            value: headerValue,
            tristate: true,
            semanticLabel: 'Select all',
            onChanged: pageRows.isEmpty
                ? null
                : (_) => _togglePage(pageRows, headerValue != true),
          ),
        ),
      for (final c in visible)
        RubberTableColumn(
          width: c.width,
          flex: c.flex,
          alignment: c.alignment,
          header: c.sortValue == null
              ? Text(c.label)
              : _SortHeader(
                  label: c.label,
                  direction: _sortId == c.id ? (_ascending ? 1 : -1) : 0,
                  alignment: c.alignment,
                  onPressed: () => _sort(c.id),
                ),
        ),
      if (actions != null && actions.isNotEmpty)
        const RubberTableColumn(
          width: 56,
          alignment: AlignmentDirectional.centerEnd,
        ),
    ];

    final rows = [
      for (final r in pageRows)
        RubberTableRow(
          selected: _selected.contains(_id(r)),
          cells: [
            if (widget.selectable)
              RubberCheckbox(
                value: _selected.contains(_id(r)),
                semanticLabel: 'Select row',
                onChanged: (_) => _toggleRow(r),
              ),
            for (final c in visible) c.cell(context, r),
            if (actions != null && actions.isNotEmpty)
              _RowActions<T>(
                row: r,
                actions: actions,
                title: widget.actionsLabel,
              ),
          ],
        ),
    ];

    final hideable = [
      for (final c in widget.columns)
        if (c.hideable) c,
    ];

    final toolbar = Row(
      children: [
        if (widget.filterText != null)
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: RubberInput(
                controller: _filter,
                placeholder: widget.filterPlaceholder,
                leading: const RubberIcon(RubberIcons.search),
                onChanged: (_) => setState(() => _page = 0),
              ),
            ),
          ),
        const Spacer(),
        if (widget.showColumnToggle && hideable.isNotEmpty) ...[
          const SizedBox(width: 12),
          RubberPopover(
            align: RubberAlign.end,
            width: 200,
            padding: const EdgeInsets.all(12),
            builder: (context, controller) => RubberButton(
              variant: RubberButtonVariant.outline,
              onPressed: controller.toggle,
              trailing: const RubberIcon(RubberIcons.chevronDown),
              child: const Text('Columns'),
            ),
            content: ValueListenableBuilder<int>(
              valueListenable: _columnsChanged,
              builder: (context, _, _) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < hideable.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    RubberCheckbox(
                      value: !_hidden.contains(hideable[i].id),
                      size: 20,
                      onChanged: (_) => _toggleColumn(hideable[i].id),
                      label: Text(hideable[i].label),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );

    final status = widget.selectable
        ? '$selectedCount of ${filtered.length} row(s) selected.'
        : 'Page ${page + 1} of $pageCount';

    final footer = Row(
      children: [
        Expanded(
          child: Text(
            status,
            style: theme.typography.small.copyWith(
              color: theme.mutedForeground,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        RubberButton(
          variant: RubberButtonVariant.outline,
          size: RubberButtonSize.sm,
          onPressed: page > 0 ? () => setState(() => _page = page - 1) : null,
          child: const Text('Previous'),
        ),
        const SizedBox(width: 8),
        RubberButton(
          variant: RubberButtonVariant.outline,
          size: RubberButtonSize.sm,
          onPressed: page < pageCount - 1
              ? () => setState(() => _page = page + 1)
              : null,
          child: const Text('Next'),
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        toolbar,
        const SizedBox(height: 14),
        RubberTable(
          columns: columns,
          rows: rows,
          striped: widget.striped,
          minWidth: widget.minWidth,
          empty: Text(widget.emptyMessage),
        ),
        const SizedBox(height: 12),
        footer,
      ],
    );
  }
}

/// A ghost header button: label plus a chevron that flips on a spring.
class _SortHeader extends StatelessWidget {
  const _SortHeader({
    required this.label,
    required this.direction,
    required this.alignment,
    required this.onPressed,
  });

  final String label;

  /// 0 = not sorted, 1 = ascending, -1 = descending.
  final int direction;
  final AlignmentGeometry alignment;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final end = alignment.resolve(Directionality.of(context)).x > 0.5;
    final button = RubberButton(
      variant: RubberButtonVariant.ghost,
      size: RubberButtonSize.sm,
      onPressed: onPressed,
      semanticLabel: direction == 0
          ? 'Sort by $label'
          : 'Sorted by $label, ${direction > 0 ? 'ascending' : 'descending'}',
      trailing: _SortChevron(direction: direction),
      child: Text(label),
    );
    // Line the label up with the cells below despite the button padding.
    return Transform.translate(
      offset: Offset(end ? 12 : -12, 0),
      child: button,
    );
  }
}

class _SortChevron extends StatefulWidget {
  const _SortChevron({required this.direction});

  final int direction;

  @override
  State<_SortChevron> createState() => _SortChevronState();
}

class _SortChevronState extends State<_SortChevron>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 320,
    damping: 14,
  );

  late final AnimationController _turn = AnimationController.unbounded(
    vsync: this,
    value: widget.direction < 0 ? 1 : 0,
  );

  @override
  void didUpdateWidget(_SortChevron oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.direction != widget.direction && widget.direction != 0) {
      final target = widget.direction < 0 ? 1.0 : 0.0;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _turn.value = target;
      } else {
        _turn.animateWith(
          SpringSimulation(
            _spring,
            _turn.value,
            target,
            _turn.velocity,
            snapToEnd: true,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    if (widget.direction == 0) {
      return RubberIcon(
        RubberIcons.chevronsUpDown,
        size: 14,
        color: theme.mutedForeground,
      );
    }
    return TweenAnimationBuilder<double>(
      key: const ValueKey('sorted'),
      tween: Tween(begin: 0.3, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: AnimatedBuilder(
        animation: _turn,
        builder: (context, child) =>
            Transform.rotate(angle: _turn.value * math.pi, child: child),
        child: const RubberIcon(RubberIcons.chevronUp, size: 14),
      ),
    );
  }
}

/// The "..." button of a row and its rubber actions menu.
class _RowActions<T> extends StatelessWidget {
  const _RowActions({
    required this.row,
    required this.actions,
    required this.title,
  });

  final T row;
  final List<RubberDataTableAction<T>> actions;
  final String title;

  @override
  Widget build(BuildContext context) {
    return RubberAnchor(
      side: RubberSide.bottom,
      align: RubberAlign.end,
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowDown): NextFocusIntent(),
        SingleActivator(LogicalKeyboardKey.arrowUp): PreviousFocusIntent(),
      },
      builder: (context, controller, _) => RubberButton.icon(
        variant: RubberButtonVariant.ghost,
        semanticLabel: 'Open menu',
        onPressed: controller.toggle,
        icon: const RubberIcon(RubberIcons.moreHorizontal),
      ),
      overlayBuilder: (context, controller) => Semantics(
        container: true,
        explicitChildNodes: true,
        child: FocusScope(
          autofocus: true,
          child: RubberPanel(
            width: 220,
            padding: const EdgeInsets.all(6),
            child: _ActionMenu<T>(
              title: title,
              actions: actions,
              onPick: (a) {
                controller.close();
                a.onSelected(row);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionMenu<T> extends StatefulWidget {
  const _ActionMenu({
    required this.title,
    required this.actions,
    required this.onPick,
  });

  final String title;
  final List<RubberDataTableAction<T>> actions;
  final ValueChanged<RubberDataTableAction<T>> onPick;

  @override
  State<_ActionMenu<T>> createState() => _ActionMenuState<T>();
}

class _ActionMenuState<T> extends State<_ActionMenu<T>> {
  int? _hovered;
  int? _focused;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final active = _focused ?? _hovered;
    final children = <Widget>[];
    for (var i = 0; i < widget.actions.length; i++) {
      final a = widget.actions[i];
      if (a.separatorBefore && i > 0) {
        children.add(
          Container(
            height: 2,
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.glow
                      ? const Color(0x99000000)
                      : theme.surface.deep.withValues(alpha: 0.2),
                  theme.glow
                      ? theme.surface.rim.withValues(alpha: 0.12)
                      : const Color(0xE6FFFFFF),
                ],
              ),
            ),
          ),
        );
      }
      final color = a.destructive
          ? (theme.glow
                ? theme.destructive.colors.first
                : theme.destructive.deep)
          : (active == i ? theme.secondary.on : theme.foreground);
      children.add(
        RubberIndicatorTarget(
          id: i,
          child: Semantics(
            button: true,
            label: a.label,
            excludeSemantics: true,
            child: FocusableActionDetector(
              mouseCursor: SystemMouseCursors.click,
              onShowFocusHighlight: (v) => setState(
                () => _focused = v ? i : (_focused == i ? null : _focused),
              ),
              actions: <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    widget.onPick(a);
                    return null;
                  },
                ),
              },
              child: MouseRegion(
                onEnter: (_) => setState(() => _hovered = i),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onPick(a),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        if (a.icon != null) ...[
                          RubberIcon(a.icon!, size: 15, color: color),
                          const SizedBox(width: 9),
                        ],
                        Expanded(
                          child: Text(
                            a.label,
                            style: theme.textStyle.copyWith(
                              fontSize: 13.5,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
          child: Text(
            widget.title,
            style: theme.typography.small.copyWith(
              color: theme.mutedForeground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        RubberIndicator(
          active: active,
          color: theme.secondary,
          texture: RubberTexture.none,
          elevation: 0.4,
          borderRadius: 10,
          child: MouseRegion(
            onExit: (_) => setState(() => _hovered = null),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}
