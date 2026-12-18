import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo datePickerDemo = Demo(
  name: 'Date Picker',
  group: 'Forms',
  description:
      'A rubber field that pops a calendar open. The panel grows out of the field with a wobble, the '
      'selection blob oozes to the day you pick and the panel snaps shut.',
  builder: _build,
);

Widget _build(BuildContext context) => const _DatePickerDemo();

class _DatePickerDemo extends StatefulWidget {
  const _DatePickerDemo();

  @override
  State<_DatePickerDemo> createState() => _DatePickerDemoState();
}

class _DatePickerDemoState extends State<_DatePickerDemo> {
  DateTime? _date;
  RubberCalendarRange? _range;
  DateTime? _due;
  DateTime? _birthday;

  int? _age(DateTime? birthday) {
    if (birthday == null) return null;
    final now = DateTime.now();
    var age = now.year - birthday.year;
    if (now.month < birthday.month ||
        (now.month == birthday.month && now.day < birthday.day)) {
      age--;
    }
    return age;
  }

  String _relative(DateTime? d) {
    if (d == null) return 'No due date yet.';
    final now = DateTime.now();
    final days = DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    return switch (days) {
      0 => 'Due today.',
      1 => 'Due tomorrow.',
      < 0 => 'Was due ${-days} days ago.',
      _ => 'Due in $days days.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final age = _age(_birthday);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Date picker',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberDatePicker(
                value: _date,
                onChanged: (d) => setState(() => _date = d),
              ),
              const SizedBox(height: 12),
              const RubberDatePicker(
                value: null,
                onChanged: null,
                placeholder: 'Disabled',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Date range picker',
          description: 'Two months side by side: the rubber band stretches from the first day you click to the second.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberDateRangePicker(
              value: _range,
              presets: RubberDateRangePickerPreset.defaults,
              onChanged: (r) => setState(() => _range = r),
            ),
          ),
        ),
        DemoSection(
          title: 'With presets',
          description: 'Shortcuts in a side column; one rubber blob follows the hovered entry.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberDatePicker(
                value: _due,
                placeholder: 'Pick a due date',
                presets: RubberDatePickerPreset.defaults,
                minDate: today,
                onChanged: (d) => setState(() => _due = d),
              ),
              const SizedBox(height: 10),
              DemoCaption(_relative(_due)),
            ],
          ),
        ),
        DemoSection(
          title: 'Date of birth',
          description: 'Click the month caption to jump between years.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RubberLabel('Date of birth'),
              const SizedBox(height: 8),
              RubberDatePicker(
                value: _birthday,
                placeholder: 'Select your birthday',
                yearPicker: true,
                maxDate: today,
                minDate: DateTime(1900),
                onChanged: (d) => setState(() => _birthday = d),
              ),
              const SizedBox(height: 10),
              DemoCaption(
                age == null
                    ? 'Your date of birth is used to calculate your age.'
                    : 'You are $age years old.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
