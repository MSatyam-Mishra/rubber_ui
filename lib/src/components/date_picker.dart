import 'dart:async';

import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'calendar.dart';

/// A shortcut in the side column of a [RubberDatePicker] ("Today",
/// "Tomorrow", ...). It picks today plus [days], or whatever [resolve]
/// returns.
@immutable
class RubberDatePickerPreset {
  const RubberDatePickerPreset(this.label, {this.days = 0, this.resolve});

  final String label;

  /// Offset from today in days.
  final int days;

  /// Custom rule; wins over [days].
  final DateTime Function(DateTime today)? resolve;

  /// The date this preset picks, given today's date.
  DateTime dateFor(DateTime today) =>
      resolve?.call(today) ??
      DateTime(today.year, today.month, today.day + days);

  /// Today, Tomorrow, In 3 days, In a week.
  static const List<RubberDatePickerPreset> defaults = [
    RubberDatePickerPreset('Today'),
    RubberDatePickerPreset('Tomorrow', days: 1),
    RubberDatePickerPreset('In 3 days', days: 3),
    RubberDatePickerPreset('In a week', days: 7),
  ];
}

/// A shortcut in the side column of a [RubberDateRangePicker]: the days from
/// today + [from] to today + [to], or whatever [resolve] returns.
@immutable
class RubberDateRangePickerPreset {
  const RubberDateRangePickerPreset(
    this.label, {
    this.from = 0,
    this.to = 0,
    this.resolve,
  });

  final String label;
  final int from;
  final int to;

  /// Custom rule; wins over [from] and [to].
  final RubberCalendarRange Function(DateTime today)? resolve;

  /// The range this preset picks, given today's date.
  RubberCalendarRange rangeFor(DateTime today) =>
      resolve?.call(today) ??
      RubberCalendarRange(
        start: DateTime(today.year, today.month, today.day + from),
        end: DateTime(today.year, today.month, today.day + to),
      );

  /// Next 7 days, Next 14 days, Last 7 days, Last 30 days.
  static const List<RubberDateRangePickerPreset> defaults = [
    RubberDateRangePickerPreset('Next 7 days', to: 6),
    RubberDateRangePickerPreset('Next 14 days', to: 13),
    RubberDateRangePickerPreset('Last 7 days', from: -6),
    RubberDateRangePickerPreset('Last 30 days', from: -29),
  ];
}

/// A rubber field that shows a date and pops a [RubberCalendar] open below it.
///
/// The trigger is an outline-style rubber field with a calendar icon and the
/// formatted date (or [placeholder]). The panel grows out of it with a
/// wobble; picking a day sends the blob over to it and closes the panel.
/// Optional [presets] add a side column of shortcuts.
class RubberDatePicker extends StatefulWidget {
  const RubberDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Pick a date',
    this.format,
    this.presets,
    this.minDate,
    this.maxDate,
    this.isDayDisabled,
    this.weekStartsOn = DateTime.monday,
    this.yearPicker = false,
    this.today,
    this.width = 260,
    this.side = RubberSide.bottom,
    this.align = RubberAlign.start,
    this.invalid = false,
    this.semanticLabel,
  });

  final DateTime? value;

  /// Null disables the picker.
  final ValueChanged<DateTime>? onChanged;

  /// Shown while [value] is null.
  final String placeholder;

  /// Formats the value. Defaults to "December 18, 2026".
  final String Function(DateTime date)? format;

  /// Shortcuts in a side column, e.g. [RubberDatePickerPreset.defaults].
  final List<RubberDatePickerPreset>? presets;
  final DateTime? minDate;
  final DateTime? maxDate;
  final bool Function(DateTime day)? isDayDisabled;
  final int weekStartsOn;

  /// Let the month caption open a year grid (dates of birth).
  final bool yearPicker;

  /// Overrides "today" (tests, screenshots).
  final DateTime? today;

  /// Width of the trigger; null sizes it to its text.
  final double? width;
  final RubberSide side;
  final RubberAlign align;

  /// Draws a destructive ring (validation failed).
  final bool invalid;
  final String? semanticLabel;

  @override
  State<RubberDatePicker> createState() => _RubberDatePickerState();
}

class _RubberDatePickerState extends State<RubberDatePicker> {
  final MenuController _menu = MenuController();
  Timer? _closeTimer;

  DateTime get _today => widget.today ?? DateTime.now();

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  void _pick(
    DateTime date, {
    Duration delay = const Duration(milliseconds: 220),
  }) {
    widget.onChanged?.call(date);
    _closeTimer?.cancel();
    _closeTimer = Timer(delay, () {
      if (mounted) _menu.close();
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final presets = widget.presets;
    return _PickerFrame(
      controller: _menu,
      text: value == null
          ? null
          : (widget.format?.call(value) ?? RubberCalendar.formatDate(value)),
      placeholder: widget.placeholder,
      width: widget.width,
      enabled: widget.onChanged != null,
      invalid: widget.invalid,
      semanticLabel: widget.semanticLabel,
      side: widget.side,
      align: widget.align,
      presets: presets == null ? null : [for (final p in presets) p.label],
      onPreset: (i) => _pick(
        presets![i].dateFor(_today),
        delay: const Duration(milliseconds: 380),
      ),
      calendar: (context) => RubberCalendar(
        surface: false,
        autofocus: true,
        selected: value,
        onSelected: widget.onChanged == null ? null : _pick,
        initialMonth: value,
        minDate: widget.minDate,
        maxDate: widget.maxDate,
        isDayDisabled: widget.isDayDisabled,
        weekStartsOn: widget.weekStartsOn,
        yearPicker: widget.yearPicker,
        today: widget.today,
      ),
    );
  }
}

/// Like [RubberDatePicker] but picks a [RubberCalendarRange] on a calendar
/// that shows [numberOfMonths] months; the rubber band stretches from the
/// first tapped day to the second, then the panel closes.
class RubberDateRangePicker extends StatefulWidget {
  const RubberDateRangePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Pick a date range',
    this.format,
    this.presets,
    this.numberOfMonths = 2,
    this.minDate,
    this.maxDate,
    this.isDayDisabled,
    this.weekStartsOn = DateTime.monday,
    this.today,
    this.width = 300,
    this.side = RubberSide.bottom,
    this.align = RubberAlign.start,
    this.invalid = false,
    this.semanticLabel,
  });

  final RubberCalendarRange? value;

  /// Called on every tap (the first tap gives a range without an end).
  /// Null disables the picker.
  final ValueChanged<RubberCalendarRange>? onChanged;
  final String placeholder;

  /// Formats the value. Defaults to "Dec 18, 2026 - Jan 4, 2027".
  final String Function(RubberCalendarRange range)? format;

  /// Shortcuts in a side column, e.g. [RubberDateRangePickerPreset.defaults].
  final List<RubberDateRangePickerPreset>? presets;
  final int numberOfMonths;
  final DateTime? minDate;
  final DateTime? maxDate;
  final bool Function(DateTime day)? isDayDisabled;
  final int weekStartsOn;
  final DateTime? today;
  final double? width;
  final RubberSide side;
  final RubberAlign align;
  final bool invalid;
  final String? semanticLabel;

  /// The default text for a range.
  static String formatRange(RubberCalendarRange range) {
    final start = RubberCalendar.formatDate(range.start, short: true);
    if (range.end == null) return '$start - ...';
    return '$start - ${RubberCalendar.formatDate(range.end!, short: true)}';
  }

  @override
  State<RubberDateRangePicker> createState() => _RubberDateRangePickerState();
}

class _RubberDateRangePickerState extends State<RubberDateRangePicker> {
  final MenuController _menu = MenuController();
  Timer? _closeTimer;

  DateTime get _today => widget.today ?? DateTime.now();

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  void _pick(
    RubberCalendarRange range, {
    Duration delay = const Duration(milliseconds: 420),
  }) {
    widget.onChanged?.call(range);
    _closeTimer?.cancel();
    if (!range.isComplete) return;
    _closeTimer = Timer(delay, () {
      if (mounted) _menu.close();
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final presets = widget.presets;
    return _PickerFrame(
      controller: _menu,
      text: value == null
          ? null
          : (widget.format?.call(value) ??
                RubberDateRangePicker.formatRange(value)),
      placeholder: widget.placeholder,
      width: widget.width,
      enabled: widget.onChanged != null,
      invalid: widget.invalid,
      semanticLabel: widget.semanticLabel,
      side: widget.side,
      align: widget.align,
      presets: presets == null ? null : [for (final p in presets) p.label],
      onPreset: (i) => _pick(
        presets![i].rangeFor(_today),
        delay: const Duration(milliseconds: 520),
      ),
      calendar: (context) => RubberCalendar(
        mode: RubberCalendarMode.range,
        surface: false,
        autofocus: true,
        numberOfMonths: widget.numberOfMonths,
        selectedRange: value,
        onRangeChanged: widget.onChanged == null ? null : _pick,
        initialMonth: value?.start,
        minDate: widget.minDate,
        maxDate: widget.maxDate,
        isDayDisabled: widget.isDayDisabled,
        weekStartsOn: widget.weekStartsOn,
        today: widget.today,
      ),
    );
  }
}

// ---------------------------------------------------------------- frame

class _PickerFrame extends StatelessWidget {
  const _PickerFrame({
    required this.controller,
    required this.text,
    required this.placeholder,
    required this.width,
    required this.enabled,
    required this.invalid,
    required this.semanticLabel,
    required this.side,
    required this.align,
    required this.presets,
    required this.onPreset,
    required this.calendar,
  });

  final MenuController controller;
  final String? text;
  final String placeholder;
  final double? width;
  final bool enabled;
  final bool invalid;
  final String? semanticLabel;
  final RubberSide side;
  final RubberAlign align;
  final List<String>? presets;
  final ValueChanged<int> onPreset;
  final WidgetBuilder calendar;

  @override
  Widget build(BuildContext context) {
    return RubberAnchor(
      controller: controller,
      side: side,
      align: align,
      gap: 8,
      builder: (context, controller, _) => _DateTrigger(
        text: text,
        placeholder: placeholder,
        width: width,
        invalid: invalid,
        semanticLabel: semanticLabel,
        onPressed: enabled ? controller.toggle : null,
      ),
      overlayBuilder: (context, controller) {
        final theme = RubberTheme.of(context);
        return Semantics(
          container: true,
          explicitChildNodes: true,
          child: FocusScope(
            autofocus: true,
            child: RubberPanel(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (presets != null && presets!.isNotEmpty) ...[
                    _PresetList(labels: presets!, onPick: onPreset),
                    Container(
                      width: 2,
                      height: 280,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.glow
                                ? const Color(0x99000000)
                                : theme.surface.deep.withValues(alpha: 0.22),
                            theme.glow
                                ? theme.surface.rim.withValues(alpha: 0.12)
                                : const Color(0xE6FFFFFF),
                          ],
                        ),
                      ),
                    ),
                  ],
                  Flexible(child: calendar(context)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Outline-style rubber field showing the picked date.
class _DateTrigger extends StatefulWidget {
  const _DateTrigger({
    required this.text,
    required this.placeholder,
    required this.width,
    required this.invalid,
    required this.semanticLabel,
    required this.onPressed,
  });

  final String? text;
  final String placeholder;
  final double? width;
  final bool invalid;
  final String? semanticLabel;
  final VoidCallback? onPressed;

  @override
  State<_DateTrigger> createState() => _DateTriggerState();
}

class _DateTriggerState extends State<_DateTrigger> {
  final RubberController _body = RubberController();
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  void _press() {
    if (!_enabled) return;
    _body.jiggle(0.6);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final empty = widget.text == null;
    final label = Text(
      widget.text ?? widget.placeholder,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: theme.textStyle.copyWith(
        fontSize: 14,
        fontWeight: empty ? FontWeight.w400 : FontWeight.w500,
        color: empty ? theme.mutedForeground : theme.foreground,
      ),
    );
    final row = Row(
      mainAxisSize: widget.width == null ? MainAxisSize.min : MainAxisSize.max,
      children: [
        RubberIcon(
          RubberIcons.calendar,
          size: 16,
          color: empty ? theme.mutedForeground : theme.foreground,
        ),
        const SizedBox(width: 10),
        if (widget.width == null)
          Flexible(child: label)
        else
          Expanded(child: label),
      ],
    );
    Widget body = TweenAnimationBuilder<double>(
      tween: Tween(end: _hovered && _enabled ? 1.0 : 0.6),
      duration: const Duration(milliseconds: 170),
      builder: (context, opacity, child) => RubberBody(
        controller: _body,
        color: theme.surface,
        texture: RubberTexture.none,
        elevation: 0.6,
        surfaceOpacity: opacity,
        interactive: _enabled,
        focused: _focused,
        ringColor: widget.invalid ? theme.destructive.colors.first : null,
        ringWidth: widget.invalid ? 1.6 : 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: child,
      ),
      child: SizedBox(height: 20, child: row),
    );
    if (widget.width != null) body = SizedBox(width: widget.width, child: body);
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? (empty ? widget.placeholder : 'Date'),
      value: widget.text,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _press();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? _press : null,
          child: RubberFade(opacity: _enabled ? 1 : 0.5, child: body),
        ),
      ),
    );
  }
}

/// Side column of shortcuts; one rubber blob follows the hovered or focused
/// entry.
class _PresetList extends StatefulWidget {
  const _PresetList({required this.labels, required this.onPick});

  final List<String> labels;
  final ValueChanged<int> onPick;

  @override
  State<_PresetList> createState() => _PresetListState();
}

class _PresetListState extends State<_PresetList> {
  int? _hovered;
  int? _focused;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return SizedBox(
      width: 128,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
            child: Text(
              'Presets',
              style: theme.typography.small.copyWith(
                color: theme.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          RubberIndicator(
            active: _focused ?? _hovered,
            color: theme.secondary,
            texture: RubberTexture.none,
            elevation: 0.4,
            borderRadius: 10,
            child: MouseRegion(
              onExit: (_) => setState(() => _hovered = null),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < widget.labels.length; i++)
                    RubberIndicatorTarget(
                      id: i,
                      child: _PresetItem(
                        label: widget.labels[i],
                        color:
                            _focused == i || (_focused == null && _hovered == i)
                            ? theme.secondary.on
                            : theme.foreground,
                        onHover: () => setState(() => _hovered = i),
                        onFocus: (v) => setState(
                          () => _focused = v
                              ? i
                              : (_focused == i ? null : _focused),
                        ),
                        onTap: () => widget.onPick(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetItem extends StatelessWidget {
  const _PresetItem({
    required this.label,
    required this.color,
    required this.onHover,
    required this.onFocus,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onHover;
  final ValueChanged<bool> onFocus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: onFocus,
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => onHover(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(
                label,
                style: theme.textStyle.copyWith(fontSize: 13.5, color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
