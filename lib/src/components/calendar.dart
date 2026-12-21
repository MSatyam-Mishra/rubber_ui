import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// How a [RubberCalendar] selects days.
enum RubberCalendarMode {
  /// One day: a single rubber blob travels to the picked day.
  single,

  /// Any number of days, each popping up as a small rubber disc.
  multiple,

  /// A start and an end day joined by a stretched rubber band.
  range,
}

/// A span of days picked by a [RubberCalendar] in range mode.
///
/// [end] is null while only the start has been picked. [start] is never
/// after [end].
@immutable
class RubberCalendarRange {
  const RubberCalendarRange({required this.start, this.end});

  final DateTime start;
  final DateTime? end;

  /// Both ends have been picked.
  bool get isComplete => end != null;

  /// Number of days in the range, both ends included.
  int get lengthInDays => end == null ? 1 : (_dn(end!) - _dn(start)).abs() + 1;

  /// Whether [day] (any time on that day) lies inside the range.
  bool contains(DateTime day) {
    final d = _dn(day), s = _dn(start);
    final e = end == null ? s : _dn(end!);
    return d >= math.min(s, e) && d <= math.max(s, e);
  }

  @override
  bool operator ==(Object other) =>
      other is RubberCalendarRange &&
      _dn(other.start) == _dn(start) &&
      (other.end == null
          ? end == null
          : end != null && _dn(other.end!) == _dn(end!));

  @override
  int get hashCode => Object.hash(_dn(start), end == null ? null : _dn(end!));

  @override
  String toString() =>
      'RubberCalendarRange(${RubberCalendar.formatDate(start, short: true)} - '
      '${end == null ? '...' : RubberCalendar.formatDate(end!, short: true)})';
}

// ------------------------------------------------------------------ dates

/// Day number (days since 1970-01-01), independent of time zones and DST.
int _dn(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

DateTime _fromDn(int dn) {
  final u = DateTime.fromMillisecondsSinceEpoch(
    dn * Duration.millisecondsPerDay,
    isUtc: true,
  );
  return DateTime(u.year, u.month, u.day);
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _monthStart(DateTime d) => DateTime(d.year, d.month);
DateTime _addMonths(DateTime month, int n) =>
    DateTime(month.year, month.month + n);
int _monthIndex(DateTime d) => d.year * 12 + d.month - 1;
int _daysIn(int year, int month) => DateTime.utc(year, month + 1, 0).day;

/// A month grid of days with a rubber selection: one gooey blob that travels
/// between days (single), rubber discs that pop up (multiple) or a rubber
/// band stretched from the start to the end day (range).
///
/// The header has previous / next rubber buttons; changing month slides the
/// grid over with a springy settle. Today has a ring. Supports min / max
/// dates, a disabled-day predicate, outside days, Monday or Sunday weeks,
/// several months side by side and keyboard navigation (arrows, Home / End,
/// PageUp / PageDown for months, Shift+PageUp / PageDown for years, Enter or
/// Space to select).
///
/// Each mode has its own value + callback pair: [selected] / [onSelected],
/// [selectedDays] / [onSelectedDaysChanged], [selectedRange] /
/// [onRangeChanged]. When the callback of the current mode is null the
/// calendar is read-only.
class RubberCalendar extends StatefulWidget {
  const RubberCalendar({
    super.key,
    this.mode = RubberCalendarMode.single,
    this.selected,
    this.onSelected,
    this.selectedDays = const <DateTime>{},
    this.onSelectedDaysChanged,
    this.maxSelectedDays,
    this.selectedRange,
    this.onRangeChanged,
    this.initialMonth,
    this.onMonthChanged,
    this.numberOfMonths = 1,
    this.minDate,
    this.maxDate,
    this.isDayDisabled,
    this.showOutsideDays = true,
    this.weekStartsOn = DateTime.monday,
    this.today,
    this.yearPicker = false,
    this.surface = true,
    this.color,
    this.cellSize = 36,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  }) : assert(numberOfMonths >= 1),
       assert(
         weekStartsOn >= DateTime.monday && weekStartsOn <= DateTime.sunday,
       );

  final RubberCalendarMode mode;

  /// Selected day in [RubberCalendarMode.single].
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelected;

  /// Selected days in [RubberCalendarMode.multiple].
  final Set<DateTime> selectedDays;
  final ValueChanged<Set<DateTime>>? onSelectedDaysChanged;

  /// Upper limit of days in multiple mode (null = unlimited).
  final int? maxSelectedDays;

  /// Selected span in [RubberCalendarMode.range]. The first tap starts a new
  /// range, the second one completes it.
  final RubberCalendarRange? selectedRange;
  final ValueChanged<RubberCalendarRange>? onRangeChanged;

  /// First month shown. Defaults to the selection, then today.
  final DateTime? initialMonth;

  /// Called with the first day of the first visible month when it changes.
  final ValueChanged<DateTime>? onMonthChanged;

  /// How many consecutive months are shown side by side.
  final int numberOfMonths;

  /// Days before [minDate] or after [maxDate] cannot be picked.
  final DateTime? minDate;
  final DateTime? maxDate;

  /// Return true to disable a day (e.g. weekends).
  final bool Function(DateTime day)? isDayDisabled;

  /// Show the trailing / leading days of neighbouring months.
  final bool showOutsideDays;

  /// First day of the week: [DateTime.monday] ... [DateTime.sunday].
  final int weekStartsOn;

  /// Overrides "today" (handy for tests and screenshots).
  final DateTime? today;

  /// Make the month caption a button that opens a year grid (handy for
  /// dates of birth).
  final bool yearPicker;

  /// Draw the calendar on its own rubber card. Turn off inside panels.
  final bool surface;

  /// Rubber of the selection. Defaults to the theme's primary.
  final RubberColor? color;

  /// Size of a day cell. Shrinks (down to 24) when space is tight.
  final double cellSize;
  final FocusNode? focusNode;

  /// Focus the day grid when first shown.
  final bool autofocus;
  final String? semanticLabel;

  /// English month names, January first.
  static const List<String> monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// English weekday names, Monday first (index = `DateTime.weekday - 1`).
  static const List<String> weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// Formats a date as "December 18, 2026" (or "Dec 18, 2026" when [short]).
  static String formatDate(DateTime date, {bool short = false}) {
    final m = monthNames[date.month - 1];
    return '${short ? m.substring(0, 3) : m} ${date.day}, ${date.year}';
  }

  @override
  State<RubberCalendar> createState() => _RubberCalendarState();
}

class _CalendarMoveIntent extends Intent {
  const _CalendarMoveIntent({
    this.days = 0,
    this.months = 0,
    this.weekEdge = 0,
  });

  final int days;
  final int months;

  /// -1 = start of week, 1 = end of week.
  final int weekEdge;
}

class _RubberCalendarState extends State<RubberCalendar>
    with TickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 240,
    damping: 21,
  );

  static const _shortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowLeft): _CalendarMoveIntent(
      days: -1,
    ),
    SingleActivator(LogicalKeyboardKey.arrowRight): _CalendarMoveIntent(
      days: 1,
    ),
    SingleActivator(LogicalKeyboardKey.arrowUp): _CalendarMoveIntent(days: -7),
    SingleActivator(LogicalKeyboardKey.arrowDown): _CalendarMoveIntent(days: 7),
    SingleActivator(LogicalKeyboardKey.pageUp): _CalendarMoveIntent(months: -1),
    SingleActivator(LogicalKeyboardKey.pageDown): _CalendarMoveIntent(
      months: 1,
    ),
    SingleActivator(LogicalKeyboardKey.pageUp, shift: true):
        _CalendarMoveIntent(months: -12),
    SingleActivator(LogicalKeyboardKey.pageDown, shift: true):
        _CalendarMoveIntent(months: 12),
    SingleActivator(LogicalKeyboardKey.home): _CalendarMoveIntent(weekEdge: -1),
    SingleActivator(LogicalKeyboardKey.end): _CalendarMoveIntent(weekEdge: 1),
    SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
  };

  late final AnimationController _slide = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  late final _CalendarFx _fx = _CalendarFx(this);
  final RubberController _card = RubberController();
  FocusNode? _ownFocus;

  late DateTime _month;
  DateTime? _fromMonth;
  int _dir = 1;
  bool _years = false;
  int _yearPage = 0;

  DateTime? _single;
  Set<DateTime> _multi = {};
  RubberCalendarRange? _range;

  late int _focusDn;
  bool _showFocus = false;
  bool _hasFocus = false;

  FocusNode get _focus =>
      widget.focusNode ??
      (_ownFocus ??= FocusNode(debugLabel: 'RubberCalendar'));

  DateTime get _today => _dateOnly(widget.today ?? DateTime.now());

  bool get _canSelect => switch (widget.mode) {
    RubberCalendarMode.single => widget.onSelected != null,
    RubberCalendarMode.multiple => widget.onSelectedDaysChanged != null,
    RubberCalendarMode.range => widget.onRangeChanged != null,
  };

  @override
  void initState() {
    super.initState();
    _single = widget.selected == null ? null : _dateOnly(widget.selected!);
    _multi = widget.selectedDays.map(_dateOnly).toSet();
    _range = _normalize(widget.selectedRange);
    final anchor =
        widget.initialMonth ??
        _single ??
        _range?.start ??
        (_multi.isEmpty ? null : (_multi.toList()..sort()).first) ??
        _today;
    _month = _clampMonth(_monthStart(anchor));
    _yearPage = _month.year - _month.year % 12;
    _focusDn = _dn(_single ?? _range?.start ?? _clampDay(_today));
    if (!_visible(_focusDn)) _focusDn = _dn(_clampDay(_month));
    _fx.syncDiscs(_multi.map(_dn).toSet(), animate: false);
    _fx.syncRange(_range, animate: false);
  }

  @override
  void didUpdateWidget(RubberCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) {
      _single = widget.selected == null ? null : _dateOnly(widget.selected!);
    }
    if (!setEquals(widget.selectedDays, oldWidget.selectedDays)) {
      _multi = widget.selectedDays.map(_dateOnly).toSet();
      _fx.syncDiscs(_multi.map(_dn).toSet());
    }
    if (widget.selectedRange != oldWidget.selectedRange) {
      _range = _normalize(widget.selectedRange);
      _fx.syncRange(_range);
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    _fx.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- helpers

  RubberCalendarRange? _normalize(RubberCalendarRange? r) {
    if (r == null) return null;
    final s = _dateOnly(r.start);
    final e = r.end == null ? null : _dateOnly(r.end!);
    if (e != null && e.isBefore(s)) {
      return RubberCalendarRange(start: e, end: s);
    }
    return RubberCalendarRange(start: s, end: e);
  }

  DateTime _clampMonth(DateTime month) {
    final min = widget.minDate, max = widget.maxDate;
    var m = month;
    if (max != null &&
        _monthIndex(m) + widget.numberOfMonths - 1 > _monthIndex(max)) {
      m = _addMonths(_monthStart(max), -(widget.numberOfMonths - 1));
    }
    if (min != null && _monthIndex(m) < _monthIndex(min)) m = _monthStart(min);
    return m;
  }

  DateTime _clampDay(DateTime day) {
    var d = day;
    if (widget.minDate != null && _dn(d) < _dn(widget.minDate!)) {
      d = _dateOnly(widget.minDate!);
    }
    if (widget.maxDate != null && _dn(d) > _dn(widget.maxDate!)) {
      d = _dateOnly(widget.maxDate!);
    }
    return d;
  }

  bool _isDisabled(DateTime day) {
    final d = _dn(day);
    if (widget.minDate != null && d < _dn(widget.minDate!)) return true;
    if (widget.maxDate != null && d > _dn(widget.maxDate!)) return true;
    return widget.isDayDisabled?.call(day) ?? false;
  }

  /// Whether a day is inside one of the visible months.
  bool _visible(int dn) {
    final i = _monthIndex(_fromDn(dn)) - _monthIndex(_month);
    return i >= 0 && i < widget.numberOfMonths;
  }

  bool get _canPrev {
    if (_years) {
      return widget.minDate == null || widget.minDate!.year < _yearPage;
    }
    return widget.minDate == null ||
        _monthIndex(_month) > _monthIndex(widget.minDate!);
  }

  bool get _canNext {
    if (_years) {
      return widget.maxDate == null || widget.maxDate!.year > _yearPage + 11;
    }
    return widget.maxDate == null ||
        _monthIndex(_month) + widget.numberOfMonths - 1 <
            _monthIndex(widget.maxDate!);
  }

  // ---------------------------------------------------------- navigation

  void _goTo(DateTime month) {
    final target = _clampMonth(_monthStart(month));
    if (target == _month) return;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    setState(() {
      _dir = target.isAfter(_month) ? 1 : -1;
      _fromMonth = reduce ? null : _month;
      _month = target;
      if (!_visible(_focusDn)) {
        // Keep the keyboard focus inside the visible months (same day number).
        final d = _fromDn(_focusDn);
        _focusDn = _dn(
          _clampDay(
            DateTime(
              target.year,
              target.month,
              math.min(d.day, _daysIn(target.year, target.month)),
            ),
          ),
        );
      }
    });
    _fx.setFocus(_focusDn, _showFocus && _hasFocus);
    if (!reduce) {
      _slide.value = 0;
      _slide
          .animateWith(SpringSimulation(_spring, 0, 1, 0, snapToEnd: true))
          .whenCompleteOrCancel(() {
            if (mounted && !_slide.isAnimating && _fromMonth != null) {
              setState(() => _fromMonth = null);
            }
          });
      if (widget.surface) _card.jiggle(0.25);
    } else {
      _slide.value = 1;
    }
    widget.onMonthChanged?.call(_month);
  }

  void _prev() {
    if (_years) {
      setState(() => _yearPage -= 12);
    } else {
      _goTo(_addMonths(_month, -1));
    }
  }

  void _next() {
    if (_years) {
      setState(() => _yearPage += 12);
    } else {
      _goTo(_addMonths(_month, 1));
    }
  }

  void _ensureVisible(int dn) {
    final m = _monthStart(_fromDn(dn));
    final i = _monthIndex(m) - _monthIndex(_month);
    if (i < 0) {
      _goTo(m);
    } else if (i >= widget.numberOfMonths) {
      _goTo(_addMonths(m, -(widget.numberOfMonths - 1)));
    }
  }

  void _toggleYears() {
    setState(() {
      _years = !_years;
      _yearPage = _month.year - _month.year % 12;
    });
  }

  void _pickYear(int year) {
    setState(() => _years = false);
    _goTo(DateTime(year, _month.month));
    if (!_visible(_focusDn)) _focusDn = _dn(_clampDay(_month));
    _fx.setFocus(_focusDn, _showFocus);
  }

  // ----------------------------------------------------------- selection

  void _tapDay(DateTime day) {
    if (!_canSelect || _isDisabled(day)) return;
    final dn = _dn(day);
    _focusDn = dn;
    _fx.setFocus(dn, _showFocus);
    switch (widget.mode) {
      case RubberCalendarMode.single:
        setState(() => _single = day);
        widget.onSelected!(day);
      case RubberCalendarMode.multiple:
        final next = {..._multi};
        if (!next.remove(day)) {
          final max = widget.maxSelectedDays;
          if (max != null && next.length >= max) {
            if (widget.surface) _card.jiggle(0.5);
            return;
          }
          next.add(day);
        }
        setState(() => _multi = next);
        _fx.syncDiscs(next.map(_dn).toSet());
        widget.onSelectedDaysChanged!(Set.unmodifiable(next));
      case RubberCalendarMode.range:
        final r = _range;
        final RubberCalendarRange next;
        if (r == null || r.end != null) {
          next = RubberCalendarRange(start: day);
        } else if (dn < _dn(r.start)) {
          next = RubberCalendarRange(start: day, end: r.start);
        } else {
          next = RubberCalendarRange(start: r.start, end: day);
        }
        setState(() => _range = next);
        _fx.syncRange(next);
        widget.onRangeChanged!(next);
    }
    _ensureVisible(dn);
  }

  // ------------------------------------------------------------ keyboard

  void _move(_CalendarMoveIntent intent) {
    var d = _fromDn(_focusDn);
    if (intent.months != 0) {
      final m = _addMonths(_monthStart(d), intent.months);
      d = DateTime(m.year, m.month, math.min(d.day, _daysIn(m.year, m.month)));
    }
    if (intent.weekEdge != 0) {
      final col = (d.weekday - widget.weekStartsOn + 7) % 7;
      d = DateTime(
        d.year,
        d.month,
        d.day + (intent.weekEdge < 0 ? -col : 6 - col),
      );
    }
    d = _clampDay(DateTime(d.year, d.month, d.day + intent.days));
    _focusDn = _dn(d);
    if (_years) setState(() => _years = false);
    _ensureVisible(_focusDn);
    _fx.setFocus(_focusDn, _showFocus);
  }

  void _focusChanged(bool focused) {
    _hasFocus = focused;
    if (focused && !_visible(_focusDn)) {
      final sel = _single ?? _range?.start;
      _focusDn = sel != null && _visible(_dn(sel))
          ? _dn(sel)
          : (_visible(_dn(_today)) ? _dn(_today) : _dn(_clampDay(_month)));
    }
    _fx.setFocus(_focusDn, _showFocus && _hasFocus);
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    _fx.reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return LayoutBuilder(
      builder: (context, constraints) =>
          _buildCalendar(context, theme, constraints),
    );
  }

  Widget _buildCalendar(
    BuildContext context,
    RubberThemeData theme,
    BoxConstraints constraints,
  ) {
    final n = widget.numberOfMonths;
    const gap = 24.0, clipPad = 6.0;
    final pad = widget.surface ? 12.0 : 0.0;
    var cell = widget.cellSize;
    if (constraints.maxWidth.isFinite) {
      final avail =
          constraints.maxWidth - 2 * pad - 2 * clipPad - gap * (n - 1);
      cell = math.min(cell, math.max(24.0, (avail / (7 * n)).floorToDouble()));
    }
    final monthW = cell * 7;
    final totalW = monthW * n + gap * (n - 1);
    final gridH = cell * 6;
    const weekdayH = 26.0;

    Widget content;
    if (_years) {
      content = SizedBox(
        width: totalW + 2 * clipPad,
        height: weekdayH + gridH + 2 * clipPad,
        child: _buildYears(theme),
      );
    } else {
      final weekdays = Padding(
        padding: const EdgeInsets.symmetric(horizontal: clipPad),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var m = 0; m < n; m++) ...[
              if (m > 0) const SizedBox(width: gap),
              for (var i = 0; i < 7; i++)
                SizedBox(
                  width: cell,
                  height: weekdayH,
                  child: Center(
                    child: Text(
                      RubberCalendar
                          .weekdayNames[(widget.weekStartsOn - 1 + i) % 7]
                          .substring(0, 2),
                      style: theme.typography.small.copyWith(
                        color: theme.mutedForeground,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      );
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: weekdays),
          _buildGridArea(context, theme, cell, monthW, totalW, gap, clipPad),
        ],
      );
    }

    final header = SizedBox(
      width: totalW + 2 * clipPad,
      height: 36,
      child: Stack(
        children: [
          Positioned.fill(child: _buildCaptions(theme, monthW, gap, clipPad)),
          Positioned(
            left: clipPad,
            top: 3,
            child: _NavButton(
              icon: RubberIcons.chevronLeft,
              label: _years ? 'Previous years' : 'Previous month',
              onPressed: _canPrev ? _prev : null,
            ),
          ),
          Positioned(
            right: clipPad,
            top: 3,
            child: _NavButton(
              icon: RubberIcons.chevronRight,
              label: _years ? 'Next years' : 'Next month',
              onPressed: _canNext ? _next : null,
            ),
          ),
        ],
      ),
    );

    Widget result = Column(
      mainAxisSize: MainAxisSize.min,
      children: [header, const SizedBox(height: 6), content],
    );
    result = DefaultTextStyle.merge(style: theme.textStyle, child: result);
    if (widget.surface) {
      result = RubberBody(
        controller: _card,
        color: theme.surface,
        padding: EdgeInsets.all(pad),
        squishiness: 0.3,
        child: result,
      );
    }
    return Semantics(
      container: true,
      label: widget.semanticLabel ?? 'Calendar',
      child: result,
    );
  }

  String _caption(DateTime month) =>
      '${RubberCalendar.monthNames[month.month - 1]} ${month.year}';

  Widget _buildCaptions(
    RubberThemeData theme,
    double monthW,
    double gap,
    double clipPad,
  ) {
    final style = theme.textStyle.copyWith(
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      color: theme.foreground,
    );
    if (_years) {
      return Center(
        child: _CaptionButton(
          label: '$_yearPage - ${_yearPage + 11}',
          style: style,
          open: true,
          onPressed: _toggleYears,
        ),
      );
    }
    Widget row(DateTime first) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var m = 0; m < widget.numberOfMonths; m++) ...[
          if (m > 0) SizedBox(width: gap),
          SizedBox(
            width: monthW,
            child: Center(
              child: m == 0 && widget.yearPicker
                  ? _CaptionButton(
                      label: _caption(_addMonths(first, m)),
                      style: style,
                      open: false,
                      onPressed: _toggleYears,
                    )
                  : Text(
                      _caption(_addMonths(first, m)),
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                    ),
            ),
          ),
        ],
      ],
    );
    final live = row(_month);
    final old = _fromMonth == null
        ? null
        : ExcludeSemantics(child: row(_fromMonth!));
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: clipPad),
      child: AnimatedBuilder(
        animation: _slide,
        builder: (context, _) {
          final t = _slide.value;
          final fading = old != null && _fromMonth != null;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (fading)
                RubberFade(
                  opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(-_dir * 28 * t, 0),
                    child: old,
                  ),
                )
              else
                const SizedBox.shrink(),
              RubberFade(
                opacity: fading ? t.clamp(0.0, 1.0) : 1,
                child: Transform.translate(
                  offset: Offset(fading ? _dir * 28 * (1 - t) : 0, 0),
                  child: live,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGridArea(
    BuildContext context,
    RubberThemeData theme,
    double cell,
    double monthW,
    double totalW,
    double gap,
    double clipPad,
  ) {
    final color = theme.resolve(widget.color ?? theme.primary);
    Widget months(DateTime first, bool live) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var m = 0; m < widget.numberOfMonths; m++) ...[
          if (m > 0) SizedBox(width: gap),
          _buildMonth(theme, color, _addMonths(first, m), cell, live),
        ],
      ],
    );

    final live = months(_month, true);
    final old = _fromMonth == null
        ? null
        : IgnorePointer(
            child: ExcludeSemantics(child: months(_fromMonth!, false)),
          );
    final travel = totalW + 2 * clipPad;

    Widget grid = AnimatedBuilder(
      animation: _slide,
      builder: (context, _) {
        final t = _slide.value;
        final sliding = old != null && _fromMonth != null;
        // Stretch a little along the direction of travel while moving fast.
        final s = sliding
            ? (_slide.velocity.abs() * 0.012).clamp(0.0, 0.06)
            : 0.0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (sliding)
              Transform.translate(
                offset: Offset(-_dir * travel * t, 0),
                child: old,
              )
            else
              const SizedBox.shrink(),
            Transform.translate(
              offset: Offset(sliding ? _dir * travel * (1 - t) : 0, 0),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(1 + s, 1 - s * 0.5, 1),
                child: live,
              ),
            ),
          ],
        );
      },
    );

    grid = RubberIndicator(
      active: widget.mode == RubberCalendarMode.single ? _single : null,
      color: color,
      circle: true,
      inflate: const EdgeInsets.all(-2.5),
      elevation: 0.8,
      child: grid,
    );

    grid = ClipRect(
      child: Padding(padding: EdgeInsets.all(clipPad), child: grid),
    );
    if (!_canSelect) grid = RubberFade(opacity: 0.55, child: grid);

    return FocusableActionDetector(
      focusNode: _focus,
      autofocus: widget.autofocus,
      shortcuts: _shortcuts,
      onShowFocusHighlight: (v) {
        _showFocus = v;
        _fx.setFocus(_focusDn, v && _hasFocus);
      },
      onFocusChange: _focusChanged,
      actions: <Type, Action<Intent>>{
        _CalendarMoveIntent: CallbackAction<_CalendarMoveIntent>(
          onInvoke: (intent) {
            _move(intent);
            return null;
          },
        ),
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _tapDay(_fromDn(_focusDn));
            return null;
          },
        ),
      },
      child: MouseRegion(onExit: (_) => _fx.hovered = null, child: grid),
    );
  }

  Widget _buildMonth(
    RubberThemeData theme,
    RubberColor color,
    DateTime month,
    double cell,
    bool live,
  ) {
    final first = _dn(month);
    final last = first + _daysIn(month.year, month.month) - 1;
    final firstCell = first - (month.weekday - widget.weekStartsOn + 7) % 7;
    final todayDn = _dn(_today);
    final singleDn = _single == null ? null : _dn(_single!);
    final rangeStart = _range == null ? null : _dn(_range!.start);
    final rangeEnd = _range?.end == null ? null : _dn(_range!.end!);
    final base = theme.textStyle.copyWith(
      fontSize: 13.5,
      height: 1.1,
      fontWeight: FontWeight.w500,
      color: theme.foreground,
    );

    bool marked(int dn) => switch (widget.mode) {
      RubberCalendarMode.single => dn == singleDn,
      RubberCalendarMode.multiple => _fx.discs[dn]?.on ?? false,
      RubberCalendarMode.range => dn == rangeStart || dn == rangeEnd,
    };

    Widget day(int dn) {
      final inMonth = dn >= first && dn <= last;
      if (!inMonth && !widget.showOutsideDays) {
        return SizedBox.square(dimension: cell);
      }
      final date = _fromDn(dn);
      final disabled = _isDisabled(date);
      final isMarked = inMonth && marked(dn);
      final isToday = dn == todayDn;
      var style = base;
      if (isMarked) {
        style = style.copyWith(color: color.on, fontWeight: FontWeight.w700);
      } else if (disabled) {
        style = style.copyWith(
          color: theme.mutedForeground.withValues(alpha: 0.45),
        );
      } else if (!inMonth) {
        style = style.copyWith(
          color: theme.mutedForeground.withValues(alpha: 0.7),
        );
      } else if (isToday) {
        style = style.copyWith(fontWeight: FontWeight.w700);
      }
      final selected = switch (widget.mode) {
        RubberCalendarMode.single => dn == singleDn,
        RubberCalendarMode.multiple => _multi.contains(date),
        RubberCalendarMode.range => _range?.contains(date) ?? false,
      };
      final label = StringBuffer()
        ..write(
          '${RubberCalendar.weekdayNames[date.weekday - 1]}, ${RubberCalendar.formatDate(date)}',
        );
      if (isToday) label.write(', today');
      Widget w = _DayCell(
        size: cell,
        text: '${date.day}',
        style: style,
        enabled: _canSelect && !disabled,
        selected: selected,
        semanticLabel: label.toString(),
        onTap: () => _tapDay(date),
        onHover: () => _fx.hovered = dn,
      );
      if (live && inMonth && widget.mode == RubberCalendarMode.single) {
        w = RubberIndicatorTarget(id: date, child: w);
      }
      return w;
    }

    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < 6; r++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (var c = 0; c < 7; c++) day(firstCell + r * 7 + c)],
          ),
      ],
    );

    return Semantics(
      container: true,
      label: _caption(month),
      child: CustomPaint(
        painter: _MonthPainter(
          fx: _fx,
          firstCell: firstCell,
          first: first,
          last: last,
          cell: cell,
          mode: widget.mode,
          color: color,
          dark: theme.glow,
          finish: theme.finish,
          today: todayDn,
          single: singleDn,
          showOutsideDays: widget.showOutsideDays,
          canHover: (dn) => _canSelect && !_isDisabled(_fromDn(dn)),
          hoverColor: theme.glow
              ? const Color(0x1FFFFFFF)
              : theme.surface.deep.withValues(alpha: 0.09),
          todayColor: theme.glow
              ? theme.focusRing
              : theme.focusRing.withValues(alpha: 0.95),
          focusColor: theme.focusRing,
        ),
        child: rows,
      ),
    );
  }

  Widget _buildYears(RubberThemeData theme) {
    final color = theme.resolve(widget.color ?? theme.primary);
    final base = theme.textStyle.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: theme.foreground,
    );
    Widget year(int y) {
      final disabled =
          (widget.minDate != null && y < widget.minDate!.year) ||
          (widget.maxDate != null && y > widget.maxDate!.year);
      final current = y == _month.year;
      return Expanded(
        child: RubberIndicatorTarget(
          id: y,
          child: Semantics(
            button: true,
            selected: current,
            enabled: !disabled,
            label: '$y',
            excludeSemantics: true,
            onTap: disabled ? null : () => _pickYear(y),
            child: MouseRegion(
              cursor: disabled
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: disabled ? null : () => _pickYear(y),
                child: Center(
                  child: Text(
                    '$y',
                    style: current
                        ? base.copyWith(
                            color: color.on,
                            fontWeight: FontWeight.w700,
                          )
                        : (disabled
                              ? base.copyWith(
                                  color: theme.mutedForeground.withValues(
                                    alpha: 0.45,
                                  ),
                                )
                              : base),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(6),
      child: RubberIndicator(
        active: _month.year,
        color: color,
        borderRadius: 12,
        inflate: const EdgeInsets.symmetric(horizontal: -6, vertical: -8),
        elevation: 0.8,
        child: Column(
          children: [
            for (var r = 0; r < 3; r++)
              Expanded(
                child: Row(
                  children: [
                    for (var c = 0; c < 4; c++) year(_yearPage + r * 4 + c),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- widgets

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.size,
    required this.text,
    required this.style,
    required this.enabled,
    required this.selected,
    required this.semanticLabel,
    required this.onTap,
    required this.onHover,
  });

  final double size;
  final String text;
  final TextStyle style;
  final bool enabled;
  final bool selected;
  final String semanticLabel;
  final VoidCallback onTap;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => onHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: SizedBox.square(
            dimension: size,
            child: Center(child: Text(text, style: style)),
          ),
        ),
      ),
    );
  }
}

/// Small round rubber button for the month navigation.
class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final RubberIcons icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberPressable(
      onPressed: onPressed,
      color: theme.secondary,
      texture: RubberTexture.none,
      circle: true,
      elevation: 0.6,
      padding: const EdgeInsets.all(7),
      semanticLabel: label,
      child: RubberIcon(icon, size: 16, color: theme.secondary.on),
    );
  }
}

/// The month caption as a button that toggles the year grid.
class _CaptionButton extends StatefulWidget {
  const _CaptionButton({
    required this.label,
    required this.style,
    required this.open,
    required this.onPressed,
  });

  final String label;
  final TextStyle style;
  final bool open;
  final VoidCallback onPressed;

  @override
  State<_CaptionButton> createState() => _CaptionButtonState();
}

class _CaptionButtonState extends State<_CaptionButton> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Semantics(
      button: true,
      expanded: widget.open,
      label: widget.open ? 'Choose month' : 'Choose year, ${widget.label}',
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: _hovered ? theme.foreground.withValues(alpha: 0.06) : null,
              border: _focused
                  ? Border.all(color: theme.focusRing, width: 2)
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.label,
                    style: widget.style,
                    maxLines: 1,
                    softWrap: false,
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: widget.open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.elasticOut,
                    child: RubberIcon(
                      RubberIcons.chevronDown,
                      size: 14,
                      color: theme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------- animations

/// A pop-in / shrink-out progress for a disc or cap.
class _Pop {
  _Pop(this.on, {this.t = 0});

  bool on;
  double t;

  double get scale {
    if (on) {
      return t >= 1 ? 1 : 1 - math.exp(-6 * t) * math.cos(12 * t) * (1 - t);
    }
    final u = t.clamp(0.0, 1.0);
    return 1 - u * u;
  }
}

/// Everything the month painters animate: hover, keyboard focus, popping
/// discs (multiple) and the stretching range band. Driven by one ticker.
class _CalendarFx extends ChangeNotifier {
  _CalendarFx(TickerProvider vsync) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool reduceMotion = false;

  int? _hovered;
  int? get hovered => _hovered;
  set hovered(int? value) {
    if (value == _hovered) return;
    _hovered = value;
    if (_band && _endDn == null) {
      _toT = (value ?? _startDn).toDouble();
      _wake();
    }
    notifyListeners();
  }

  int? _focused;
  bool _focusVisible = false;
  int? get focused => _focused;
  bool get focusVisible => _focusVisible;

  void setFocus(int? dn, bool visible) {
    if (dn == _focused && visible == _focusVisible) return;
    _focused = dn;
    _focusVisible = visible;
    notifyListeners();
  }

  // Multiple mode.
  final Map<int, _Pop> discs = {};

  void syncDiscs(Set<int> selected, {bool animate = true}) {
    var changed = false;
    for (final d in selected) {
      final p = discs[d];
      if (p == null || !p.on) {
        discs[d] = _Pop(true, t: animate ? 0 : 1);
        changed = true;
      }
    }
    for (final e in discs.entries) {
      if (e.value.on && !selected.contains(e.key)) {
        e.value
          ..on = false
          ..t = animate ? 0 : 1;
        changed = true;
      }
    }
    if (!animate) discs.removeWhere((_, p) => !p.on);
    if (changed) _wake();
  }

  // Range mode.
  bool _band = false;
  int _startDn = 0;
  int? _endDn;
  double from = 0, to = 0;
  double _fromT = 0, _toT = 0, _vFrom = 0, _vTo = 0;
  _Pop startCap = _Pop(true, t: 1);
  _Pop endCap = _Pop(true, t: 1);

  bool get band => _band;
  int get startDn => _startDn;
  int? get endDn => _endDn;

  void syncRange(RubberCalendarRange? r, {bool animate = true}) {
    if (r == null) {
      if (_band) {
        _band = false;
        notifyListeners();
      }
      return;
    }
    final s = _dn(r.start);
    final e = r.end == null ? null : _dn(r.end!);
    final fresh = !_band || s != _startDn;
    _startDn = s;
    _endDn = e;
    if (fresh) {
      _band = true;
      from = _fromT = s.toDouble();
      to = s.toDouble();
      _vFrom = _vTo = 0;
      startCap = _Pop(true, t: animate ? 0 : 1);
      endCap = _Pop(true, t: animate ? 0 : 1);
    } else {
      _fromT = s.toDouble();
      if (e != null && endCap.t >= 1) endCap = _Pop(true);
    }
    _toT = (e ?? _hovered ?? s).toDouble();
    if (!animate) {
      from = _fromT;
      to = _toT;
    }
    _wake();
  }

  void _wake() {
    if (reduceMotion) {
      _settleAll();
      notifyListeners();
      return;
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _settleAll() {
    if (_ticker.isActive) _ticker.stop();
    discs.removeWhere((_, p) => !p.on);
    for (final p in discs.values) {
      p.t = 1;
    }
    startCap.t = endCap.t = 1;
    from = _fromT;
    to = _toT;
    _vFrom = _vTo = 0;
  }

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    dt = math.min(dt, 1 / 30);
    var active = false;
    discs.removeWhere((_, p) => !p.on && p.t >= 1);
    for (final p in [...discs.values, startCap, endCap]) {
      if (p.t < 1) {
        p.t = math.min(1.0, p.t + dt / (p.on ? 0.55 : 0.18));
        active = true;
      }
    }
    if (_band) {
      const k = 300.0;
      final c = 2 * math.sqrt(k) * 0.6;
      final steps = (dt * 240).ceil();
      final h = dt / steps;
      for (var i = 0; i < steps; i++) {
        _vFrom += (-k * (from - _fromT) - c * _vFrom) * h;
        from += _vFrom * h;
        _vTo += (-k * (to - _toT) - c * _vTo) * h;
        to += _vTo * h;
      }
      final settled =
          (from - _fromT).abs() < 0.003 &&
          (to - _toT).abs() < 0.003 &&
          _vFrom.abs() < 0.02 &&
          _vTo.abs() < 0.02;
      if (settled) {
        from = _fromT;
        to = _toT;
        _vFrom = _vTo = 0;
      } else {
        active = true;
      }
    }
    notifyListeners();
    if (!active) {
      _ticker.stop();
      _last = Duration.zero;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

// ------------------------------------------------------------- painting

class _MonthPainter extends CustomPainter {
  _MonthPainter({
    required this.fx,
    required this.firstCell,
    required this.first,
    required this.last,
    required this.cell,
    required this.mode,
    required this.color,
    required this.dark,
    required this.finish,
    required this.today,
    required this.single,
    required this.showOutsideDays,
    required this.canHover,
    required this.hoverColor,
    required this.todayColor,
    required this.focusColor,
  }) : super(repaint: fx);

  final _CalendarFx fx;
  final int firstCell, first, last;
  final double cell;
  final RubberCalendarMode mode;
  final RubberColor color;
  final bool dark;
  final RubberFinish finish;
  final int today;
  final int? single;
  final bool showOutsideDays;
  final bool Function(int dn) canHover;
  final Color hoverColor, todayColor, focusColor;

  double get _shine => switch (finish) {
    RubberFinish.glossy => 1.0,
    RubberFinish.satin => 0.45,
    RubberFinish.matte => 0.0,
  };

  bool _inMonth(int dn) => dn >= first && dn <= last;
  bool _shown(int dn) =>
      dn >= firstCell &&
      dn < firstCell + 42 &&
      (showOutsideDays || _inMonth(dn));

  Offset _center(double u) {
    final i = u - firstCell;
    final row = ((i + 0.5) / 7).floor().clamp(0, 5);
    final col = i - row * 7;
    return Offset((col + 0.5) * cell, (row + 0.5) * cell);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = cell / 2 - 2.5;

    final h = fx.hovered;
    if (h != null && _shown(h) && canHover(h)) {
      final marked = switch (mode) {
        RubberCalendarMode.single => h == single,
        RubberCalendarMode.multiple => fx.discs[h]?.on ?? false,
        RubberCalendarMode.range =>
          fx.band && (h == fx.startDn || h == fx.endDn),
      };
      if (!marked) {
        canvas.drawCircle(
          _center(h.toDouble()),
          r,
          Paint()..color = hoverColor,
        );
      }
    }

    if (mode == RubberCalendarMode.range && fx.band) _paintBand(canvas, r);

    if (mode == RubberCalendarMode.multiple) {
      for (final e in fx.discs.entries) {
        if (!_shown(e.key)) continue;
        final rr = r * e.value.scale;
        if (rr < 0.5) continue;
        _paintRubber(
          canvas,
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: _center(e.key.toDouble()), radius: rr),
            Radius.circular(rr),
          ),
          color,
          dark: dark,
          shine: _shine,
          opacity: _inMonth(e.key) ? 1 : 0.4,
          elevation: 0.8,
        );
      }
    }

    if (_shown(today)) {
      canvas.drawCircle(
        _center(today.toDouble()),
        r + 1.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = todayColor,
      );
    }

    final f = fx.focused;
    if (fx.focusVisible && f != null && _shown(f)) {
      canvas.drawCircle(
        _center(f.toDouble()),
        r + 2.8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = focusColor.withValues(alpha: 0.85)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8),
      );
    }
  }

  void _paintBand(Canvas canvas, double r) {
    final preview = fx.endDn == null;
    final lo = math.min(fx.from, fx.to), hi = math.max(fx.from, fx.to);
    final a = math.max(lo - 0.5, first - 0.5),
        b = math.min(hi + 0.5, last + 0.5);
    if (b - a > 0.02) {
      final bh = cell - 9.0;
      for (var row = 0; row < 6; row++) {
        final rs = firstCell + row * 7;
        final s = math.max(a, rs - 0.5), e = math.min(b, rs + 6.5);
        if (e - s <= 0.02) continue;
        final x0 = (s - rs + 0.5) * cell + 2, x1 = (e - rs + 0.5) * cell - 2;
        if (x1 - x0 < 1) continue;
        final cy = (row + 0.5) * cell;
        _paintBandSegment(
          canvas,
          RRect.fromRectAndRadius(
            Rect.fromLTRB(x0, cy - bh / 2, x1, cy + bh / 2),
            Radius.circular(bh / 2),
          ),
          preview ? 0.55 : 1,
        );
      }
    }

    void cap(double u, double scale, double alpha) {
      final dn = u.round();
      if (!_inMonth(dn)) return;
      final rr = r * scale;
      if (rr < 0.5) return;
      _paintRubber(
        canvas,
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: _center(u), radius: rr),
          Radius.circular(rr),
        ),
        color,
        dark: dark,
        shine: _shine,
        opacity: alpha,
        elevation: 1,
      );
    }

    if (preview) {
      if (fx.to.round() != fx.startDn) cap(fx.to, 0.8, 0.45);
      cap(fx.from, fx.startCap.scale, 1);
    } else {
      cap(fx.from, fx.startCap.scale, 1);
      cap(fx.to, fx.endCap.scale, 1);
    }
  }

  void _paintBandSegment(Canvas canvas, RRect rr, double alpha) {
    final rect = rr.outerRect;
    canvas.drawRRect(
      rr.shift(const Offset(0, 1.5)),
      Paint()
        ..color = color.deep.withValues(alpha: (dark ? 0.4 : 0.16) * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    final colors = [
      for (final c in color.colors)
        c.withValues(alpha: (dark ? 0.45 : 0.55) * alpha),
    ];
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.centerLeft,
          rect.centerLeft + Offset(cell * 3.5, 0),
          colors,
          _stops(colors.length),
          TileMode.mirror,
        ),
    );
    canvas.drawRRect(
      rr.deflate(1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            const Color(0xFFFFFFFF).withValues(
              alpha: (dark ? 0.3 : 0.8) * alpha * (0.3 + 0.7 * _shine),
            ),
            const Color(0x00FFFFFF),
            color.deep.withValues(alpha: 0.2 * alpha),
          ],
          const [0.0, 0.5, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(_MonthPainter old) => true;
}

List<double> _stops(int n) => [
  for (var i = 0; i < n; i++) n == 1 ? 0.0 : i / (n - 1),
];

/// Paints a small piece of glossy rubber (disc, cap, swatch) cheaply: drop
/// shadow or glow, holographic gradient body, depth shading, lip, a
/// highlight hugging the top-left edge and a glint.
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
  canvas.drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(rect.left + rect.width * 0.4, rect.top + rect.height * 0.35),
        math.max(rect.width, rect.height) * 0.7,
        [
          color.rim.withValues(alpha: (dark ? 0.12 : 0.24) * a),
          color.rim.withValues(alpha: 0),
        ],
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
