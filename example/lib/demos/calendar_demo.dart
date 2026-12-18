import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo calendarDemo = Demo(
  name: 'Calendar',
  group: 'Forms',
  description:
      'A month grid for picking dates. The selected day is a single rubber blob that oozes from day to '
      'day, ranges stretch a rubber band across the weeks, picked days pop up as rubber discs, and months slide '
      'over with a springy settle.',
  builder: _build,
);

Widget _build(BuildContext context) => const _CalendarDemo();

class _CalendarDemo extends StatefulWidget {
  const _CalendarDemo();

  @override
  State<_CalendarDemo> createState() => _CalendarDemoState();
}

class _CalendarDemoState extends State<_CalendarDemo> {
  late final DateTime _today = _dateOnly(DateTime.now());
  late DateTime? _single = _today;
  late RubberCalendarRange? _range = RubberCalendarRange(
    start: DateTime(_today.year, _today.month, _today.day + 3),
    end: DateTime(_today.year, _today.month, _today.day + 12),
  );
  late Set<DateTime> _days = {
    DateTime(_today.year, _today.month, 4),
    DateTime(_today.year, _today.month, 11),
    DateTime(_today.year, _today.month, 12),
  };
  DateTime? _meeting;
  DateTime? _sunday;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _weekend(DateTime d) =>
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

  String _rangeText() {
    final r = _range;
    if (r == null) return 'Pick the first day.';
    if (r.end == null) {
      return 'From ${RubberCalendar.formatDate(r.start)}: now pick the last day.';
    }
    return '${RubberCalendar.formatDate(r.start, short: true)} - ${RubberCalendar.formatDate(r.end!, short: true)} '
        '(${r.lengthInDays} days)';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Single date',
          description: 'Click days or use the arrow keys (PageUp / PageDown change month, Enter selects).',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberCalendar(
                selected: _single,
                onSelected: (d) => setState(() => _single = d),
              ),
              const SizedBox(height: 12),
              DemoCaption(
                _single == null
                    ? 'No date selected.'
                    : 'Selected: ${RubberCalendar.formatDate(_single!)}',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Range across two months',
          description: 'The first click drops a cap, hovering stretches the rubber band, the second click pins it.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberCalendar(
                mode: RubberCalendarMode.range,
                numberOfMonths: 2,
                selectedRange: _range,
                onRangeChanged: (r) => setState(() => _range = r),
              ),
              const SizedBox(height: 12),
              DemoCaption(_rangeText()),
            ],
          ),
        ),
        DemoSection(
          title: 'Multiple days',
          description:
              'Each picked day pops up as its own rubber disc (up to 6).',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberCalendar(
                mode: RubberCalendarMode.multiple,
                selectedDays: _days,
                maxSelectedDays: 6,
                color: RubberColor.bubblegum,
                onSelectedDaysChanged: (d) => setState(() => _days = d),
              ),
              const SizedBox(height: 12),
              DemoCaption('${_days.length} of 6 days picked.'),
            ],
          ),
        ),
        DemoSection(
          title: 'Disabled days and week start',
          description:
              'Weekends and past days are disabled on the left; the right one starts on Sunday and hides '
              'outside days.',
          child: DemoWrap(
            spacing: 18,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RubberCalendar(
                    selected: _meeting,
                    minDate: _today,
                    isDayDisabled: _weekend,
                    color: RubberColor.lime,
                    onSelected: (d) => setState(() => _meeting = d),
                  ),
                  const SizedBox(height: 10),
                  DemoCaption(
                    _meeting == null
                        ? 'Book a weekday.'
                        : 'Meeting on ${RubberCalendar.formatDate(_meeting!)}',
                  ),
                ],
              ),
              RubberCalendar(
                selected: _sunday,
                weekStartsOn: DateTime.sunday,
                showOutsideDays: false,
                color: RubberColor.honey,
                onSelected: (d) => setState(() => _sunday = d),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
