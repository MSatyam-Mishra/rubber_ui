import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/src/components/calendar.dart';
import 'package:rubber_ui/src/components/carousel.dart';
import 'package:rubber_ui/src/components/chart.dart';
import 'package:rubber_ui/src/components/checkbox.dart';
import 'package:rubber_ui/src/components/data_table.dart';
import 'package:rubber_ui/src/components/date_picker.dart';
import 'package:rubber_ui/src/components/table.dart';
import 'package:rubber_ui/src/foundation/rubber_app.dart';
import 'package:rubber_ui/src/foundation/rubber_indicator.dart';
import 'package:rubber_ui/src/foundation/rubber_theme.dart';

Widget app(Widget child) => RubberApp(
  theme: RubberThemeData.light(alive: false),
  home: Align(
    alignment: Alignment.topLeft,
    child: Padding(padding: const EdgeInsets.all(40), child: child),
  ),
);

Future<void> frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

final DateTime today = DateTime(2026, 12, 18);

void main() {
  group('RubberCalendar', () {
    testWidgets('single mode selects a day and moves the blob there', (
      tester,
    ) async {
      DateTime? picked;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberCalendar(
              today: today,
              selected: picked,
              onSelected: (d) => setState(() => picked = d),
            ),
          ),
        ),
      );
      await frames(tester);
      expect(find.text('December 2026'), findsOneWidget);
      await tester.tap(find.text('10').first);
      await frames(tester);
      expect(picked, DateTime(2026, 12, 10));
      final indicator = tester.widget<RubberIndicator>(
        find.byType(RubberIndicator),
      );
      expect(indicator.active, DateTime(2026, 12, 10));
    });

    testWidgets('navigates months with buttons and keyboard', (tester) async {
      DateTime? month;
      await tester.pumpWidget(
        app(
          RubberCalendar(
            today: today,
            onSelected: (_) {},
            onMonthChanged: (m) => month = m,
            autofocus: true,
          ),
        ),
      );
      await frames(tester);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await frames(tester);
      expect(find.text('January 2027'), findsOneWidget);
      expect(month, DateTime(2027));
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await frames(tester);
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await frames(tester);
      expect(find.text('November 2026'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await frames(tester);
      expect(find.text('December 2026'), findsOneWidget);
    });

    testWidgets('keyboard arrows move focus and Enter selects', (tester) async {
      DateTime? picked;
      await tester.pumpWidget(
        app(
          RubberCalendar(
            today: today,
            autofocus: true,
            onSelected: (d) => picked = d,
          ),
        ),
      );
      await frames(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(picked, DateTime(2026, 12, 26));
      // Moving past the end of the month slides to the next one.
      for (var i = 0; i < 2; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await frames(tester);
      expect(find.text('January 2027'), findsOneWidget);
    });

    testWidgets('disabled days, min and max cannot be picked', (tester) async {
      final picked = <DateTime>[];
      await tester.pumpWidget(
        app(
          RubberCalendar(
            today: today,
            minDate: DateTime(2026, 12, 5),
            maxDate: DateTime(2026, 12, 28),
            isDayDisabled: (d) =>
                d.weekday == DateTime.saturday || d.weekday == DateTime.sunday,
            onSelected: picked.add,
          ),
        ),
      );
      await frames(tester);
      await tester.tap(find.text('3').first); // before min
      await tester.tap(find.text('19').first); // saturday
      await tester.tap(find.text('30').first); // after max
      await tester.tap(find.text('17').first); // thursday: fine
      await frames(tester);
      expect(picked, [DateTime(2026, 12, 17)]);
      // Both directions are blocked by min / max.
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await tester.tap(find.bySemanticsLabel('Next month'));
      await frames(tester);
      expect(find.text('December 2026'), findsOneWidget);
    });

    testWidgets('multiple mode toggles days', (tester) async {
      Set<DateTime> days = {};
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberCalendar(
              mode: RubberCalendarMode.multiple,
              today: today,
              selectedDays: days,
              onSelectedDaysChanged: (d) => setState(() => days = d),
            ),
          ),
        ),
      );
      await frames(tester);
      await tester.tap(find.text('8').first);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('9').first);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('12').first);
      await frames(tester);
      expect(days, {
        DateTime(2026, 12, 8),
        DateTime(2026, 12, 9),
        DateTime(2026, 12, 12),
      });
      await tester.tap(find.text('9').first);
      await frames(tester);
      expect(days, {DateTime(2026, 12, 8), DateTime(2026, 12, 12)});
    });

    testWidgets('range mode picks start then end across two months', (
      tester,
    ) async {
      RubberCalendarRange? range;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberCalendar(
              mode: RubberCalendarMode.range,
              numberOfMonths: 2,
              today: today,
              showOutsideDays: false,
              selectedRange: range,
              onRangeChanged: (r) => setState(() => range = r),
            ),
          ),
        ),
      );
      await frames(tester);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('January 2027'), findsOneWidget);
      await tester.tap(find.text('28').first);
      await frames(tester);
      expect(range, RubberCalendarRange(start: DateTime(2026, 12, 28)));
      expect(range!.isComplete, isFalse);
      // Hovering previews the band (no state change).
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('30').first));
      await frames(tester, 5);
      await tester.tap(find.text('4').last);
      await frames(tester);
      expect(
        range,
        RubberCalendarRange(
          start: DateTime(2026, 12, 28),
          end: DateTime(2027, 1, 4),
        ),
      );
      expect(range!.lengthInDays, 8);
      expect(range!.contains(DateTime(2027, 1, 1, 15)), isTrue);
      // A third tap starts over.
      await tester.tap(find.text('10').first);
      await frames(tester);
      expect(range, RubberCalendarRange(start: DateTime(2026, 12, 10)));
    });

    testWidgets('read-only without a callback and Sunday weeks', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(RubberCalendar(today: today, weekStartsOn: DateTime.sunday)),
      );
      await frames(tester);
      expect(find.text('Su'), findsOneWidget);
      final first = tester.getTopLeft(find.text('Su'));
      final second = tester.getTopLeft(find.text('Mo'));
      expect(first.dx, lessThan(second.dx));
      await tester.tap(find.text('10').first);
      await frames(tester);
      expect(
        tester.widget<RubberIndicator>(find.byType(RubberIndicator)).active,
        isNull,
      );
    });

    testWidgets('year picker jumps to another year', (tester) async {
      await tester.pumpWidget(
        app(RubberCalendar(today: today, yearPicker: true, onSelected: (_) {})),
      );
      await frames(tester);
      await tester.tap(find.text('December 2026'));
      await frames(tester);
      expect(find.text('2016 - 2027'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Previous years'));
      await frames(tester);
      await tester.tap(find.text('2007'));
      await frames(tester);
      expect(find.text('December 2007'), findsOneWidget);
    });
  });

  group('RubberDatePicker', () {
    testWidgets('opens a calendar, picks a day and closes', (tester) async {
      DateTime? value;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberDatePicker(
              today: today,
              value: value,
              onChanged: (d) => setState(() => value = d),
            ),
          ),
        ),
      );
      expect(find.text('Pick a date'), findsOneWidget);
      await tester.tap(find.text('Pick a date'));
      await frames(tester);
      expect(find.byType(RubberCalendar), findsOneWidget);
      await tester.tap(find.text('24'));
      await frames(tester);
      expect(value, DateTime(2026, 12, 24));
      expect(find.byType(RubberCalendar), findsNothing);
      expect(find.text('December 24, 2026'), findsOneWidget);
    });

    testWidgets('presets pick a date', (tester) async {
      DateTime? value;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberDatePicker(
              today: today,
              value: value,
              presets: RubberDatePickerPreset.defaults,
              onChanged: (d) => setState(() => value = d),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pick a date'));
      await frames(tester);
      await tester.tap(find.text('In a week'));
      await frames(tester, 30);
      expect(value, DateTime(2026, 12, 25));
      expect(find.byType(RubberCalendar), findsNothing);
    });

    testWidgets('disabled picker does not open', (tester) async {
      await tester.pumpWidget(
        app(const RubberDatePicker(value: null, onChanged: null)),
      );
      await tester.tap(find.text('Pick a date'));
      await frames(tester);
      expect(find.byType(RubberCalendar), findsNothing);
    });

    testWidgets('range picker closes once both ends are picked', (
      tester,
    ) async {
      RubberCalendarRange? value;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberDateRangePicker(
              today: today,
              value: value,
              onChanged: (r) => setState(() => value = r),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pick a date range'));
      await frames(tester);
      expect(find.text('January 2027'), findsOneWidget);
      await tester.tap(find.text('21').first);
      await frames(tester);
      expect(find.byType(RubberCalendar), findsOneWidget);
      await tester.tap(find.text('23').first);
      await frames(tester, 30);
      expect(
        value,
        RubberCalendarRange(
          start: DateTime(2026, 12, 21),
          end: DateTime(2026, 12, 23),
        ),
      );
      expect(find.byType(RubberCalendar), findsNothing);
      expect(find.text('Dec 21, 2026 - Dec 23, 2026'), findsOneWidget);
    });
  });

  group('RubberCarousel', () {
    List<Widget> slides(int n) => [
      for (var i = 1; i <= n; i++) Center(child: Text('Slide $i')),
    ];

    testWidgets('arrows, dots and callbacks change the slide', (tester) async {
      final pages = <int>[];
      final controller = RubberCarouselController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 400,
            child: RubberCarousel(
              items: slides(5),
              controller: controller,
              onPageChanged: pages.add,
            ),
          ),
        ),
      );
      await frames(tester);
      expect(find.text('Slide 1'), findsOneWidget);
      expect(controller.pageCount, 5);
      // Previous is disabled on the first slide.
      await tester.tap(find.bySemanticsLabel('Previous slide'));
      await frames(tester);
      expect(controller.page, 0);
      await tester.tap(find.bySemanticsLabel('Next slide'));
      await frames(tester);
      expect(controller.page, 1);
      expect(pages, [1]);
      expect(find.text('Slide 2'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Go to slide 4'));
      await frames(tester);
      expect(controller.page, 3);
      controller.previous();
      await frames(tester);
      expect(controller.page, 2);
      final dots = tester.widget<RubberIndicator>(find.byType(RubberIndicator));
      expect(dots.active, 2);
    });

    testWidgets('keyboard arrows step through slides', (tester) async {
      final controller = RubberCarouselController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 400,
            child: RubberCarousel(items: slides(3), controller: controller),
          ),
        ),
      );
      await frames(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await frames(tester);
      expect(controller.page, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await frames(tester);
      expect(controller.page, 0);
      // Past the start: a rubber bump, no change.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await frames(tester);
      expect(controller.page, 0);
    });

    testWidgets('dragging past the edge stretches and springs back', (
      tester,
    ) async {
      final controller = RubberCarouselController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 400,
            child: RubberCarousel(
              items: slides(3),
              controller: controller,
              showArrows: false,
            ),
          ),
        ),
      );
      await frames(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Slide 1')),
      );
      for (var i = 0; i < 8; i++) {
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final stretched = tester.getRect(find.text('Slide 1'));
      await gesture.up();
      await frames(tester, 30);
      final settled = tester.getRect(find.text('Slide 1'));
      expect(stretched.width, greaterThan(settled.width));
      expect(controller.page, 0);
      // A real swipe moves on.
      await tester.fling(find.text('Slide 1'), const Offset(-300, 0), 1200);
      await frames(tester, 30);
      expect(controller.page, 1);
    });

    testWidgets('loops around both ends', (tester) async {
      final looping = RubberCarouselController();
      addTearDown(looping.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 500,
            child: RubberCarousel(
              items: slides(3),
              controller: looping,
              loop: true,
              height: 120,
            ),
          ),
        ),
      );
      await frames(tester);
      looping.previous();
      await frames(tester);
      expect(looping.page, 2);
      expect(find.text('Slide 3'), findsOneWidget);
      looping.next();
      await frames(tester);
      expect(looping.page, 0);
      looping.animateTo(2);
      await frames(tester);
      expect(looping.page, 2);
    });

    testWidgets('shows several slides per view and autoplays', (tester) async {
      final multi = RubberCarouselController();
      addTearDown(multi.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 600,
            child: RubberCarousel(
              items: slides(5),
              controller: multi,
              viewportFraction: 1 / 3,
              autoplay: const Duration(seconds: 2),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(multi.pageCount, 3);
      expect(find.text('Slide 1'), findsOneWidget);
      expect(find.text('Slide 3'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2100));
      await frames(tester, 15);
      expect(multi.page, 1);
      await tester.pump(const Duration(milliseconds: 1300));
      await frames(tester, 15);
      expect(multi.page, 2);
      // At the end autoplay rewinds to the start.
      await tester.pump(const Duration(milliseconds: 1300));
      await frames(tester, 15);
      expect(multi.page, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('vertical carousel uses up and down buttons', (tester) async {
      final controller = RubberCarouselController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: RubberCarousel(
              items: slides(3),
              axis: Axis.vertical,
              height: 200,
              controller: controller,
            ),
          ),
        ),
      );
      await frames(tester);
      await tester.tap(find.bySemanticsLabel('Next slide'));
      await frames(tester);
      expect(controller.page, 1);
      expect(
        tester.getCenter(find.bySemanticsLabel('Next slide')).dy,
        greaterThan(
          tester.getCenter(find.bySemanticsLabel('Previous slide')).dy,
        ),
      );
    });
  });

  group('Charts', () {
    const months = ['January', 'February', 'March', 'April', 'May', 'June'];
    const series = [
      RubberChartSeries(name: 'Desktop', values: [186, 305, 237, 73, 209, 214]),
      RubberChartSeries(name: 'Mobile', values: [80, 200, 120, 190, 130, 140]),
    ];

    Future<TestGesture> hoverAt(WidgetTester tester, Offset position) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(position);
      await frames(tester, 10);
      return mouse;
    }

    testWidgets('bar chart grows in, shows axes and a tooltip on hover', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 500,
            child: RubberBarChart(
              labels: months,
              series: series,
              labelFormatter: (l) => l.substring(0, 3),
            ),
          ),
        ),
      );
      await frames(tester, 30);
      expect(find.text('Jan'), findsOneWidget);
      expect(find.text('Desktop'), findsOneWidget); // legend
      expect(find.text('300'), findsOneWidget); // y axis
      final chart = tester.getTopLeft(find.byType(RubberBarChart));
      // Second category ("February") of a 6 category plot from x=46 to x=492.
      final mouse = await hoverAt(
        tester,
        chart + Offset(46 + (446 / 6) * 1.5, 150),
      );
      expect(find.text('February'), findsOneWidget);
      expect(find.text('305'), findsOneWidget);
      expect(find.text('200'), findsWidgets);
      await mouse.moveTo(Offset.zero);
      await frames(tester, 10);
      expect(find.text('February'), findsNothing);
    });

    testWidgets('stacked bars, line and area charts render and hover', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const RubberBarChart(
                  labels: months,
                  series: series,
                  stacked: true,
                  height: 160,
                  showLegend: false,
                ),
                const RubberLineChart(
                  labels: months,
                  series: series,
                  height: 160,
                  showLegend: false,
                ),
                RubberAreaChart(
                  labels: months,
                  series: series,
                  stacked: true,
                  height: 160,
                  valueFormatter: (v) => '${v.round()} visits',
                ),
              ],
            ),
          ),
        ),
      );
      await frames(tester, 30);
      expect(find.byType(RubberAreaChart), findsOneWidget);
      // Stacked bars scale to the stack total (305 + 200 = 505 -> 600).
      expect(find.text('600'), findsOneWidget);
      final area = tester.getTopLeft(find.byType(RubberAreaChart));
      await hoverAt(tester, area + const Offset(46 + 14, 60));
      // Three axis labels plus the tooltip title.
      expect(find.text('January'), findsNWidgets(4));
      expect(find.text('186 visits'), findsOneWidget);
    });

    testWidgets('donut shows the total and a hovered slice', (tester) async {
      await tester.pumpWidget(
        app(
          const RubberPieChart(
            size: 240,
            centerLabel: 'Visitors',
            slices: [
              RubberChartSlice(label: 'Chrome', value: 275),
              RubberChartSlice(label: 'Safari', value: 200),
              RubberChartSlice(label: 'Firefox', value: 187),
              RubberChartSlice(label: 'Edge', value: 173),
              RubberChartSlice(label: 'Other', value: 90),
            ],
          ),
        ),
      );
      await frames(tester, 30);
      expect(find.text('925'), findsOneWidget);
      expect(find.text('Visitors'), findsOneWidget);
      expect(find.text('Chrome'), findsOneWidget); // legend
      final pie = tester.getTopLeft(find.byType(RubberPieChart));
      // Just clockwise of 12 o'clock, inside the ring: Chrome.
      await hoverAt(tester, pie + const Offset(120 + 25, 120 - 82));
      expect(find.text('Chrome'), findsNWidgets(2));
      expect(find.text('275'), findsOneWidget);
    });
  });

  group('RubberTable', () {
    testWidgets(
      'renders header, rows, footer and caption; taps and hovers rows',
      (tester) async {
        final tapped = <int>[];
        await tester.pumpWidget(
          app(
            SizedBox(
              width: 500,
              child: RubberTable(
                caption: const Text('A list of your recent invoices.'),
                columns: const [
                  RubberTableColumn(header: Text('Invoice'), width: 100),
                  RubberTableColumn(header: Text('Status')),
                  RubberTableColumn(
                    header: Text('Amount'),
                    alignment: AlignmentDirectional.centerEnd,
                  ),
                ],
                rows: [
                  for (var i = 0; i < 3; i++)
                    RubberTableRow(
                      selected: i == 1,
                      onTap: () => tapped.add(i),
                      cells: [
                        Text('INV00${i + 1}'),
                        const Text('Paid'),
                        Text('\$${(i + 1) * 100}.00'),
                      ],
                    ),
                ],
                footer: const [Text('Total'), SizedBox(), Text('\$600.00')],
              ),
            ),
          ),
        );
        await frames(tester);
        expect(find.text('Invoice'), findsOneWidget);
        expect(find.text('INV002'), findsOneWidget);
        expect(find.text('\$600.00'), findsOneWidget);
        expect(find.text('A list of your recent invoices.'), findsOneWidget);
        // Amounts are right aligned.
        expect(
          tester.getTopRight(find.text('\$100.00')).dx,
          closeTo(tester.getTopRight(find.text('\$600.00')).dx, 1),
        );
        await tester.tap(find.text('INV003'));
        expect(tapped, [2]);
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(find.text('INV002')));
        await frames(tester, 5);
        expect(
          tester.widget<RubberIndicator>(find.byType(RubberIndicator)).active,
          1,
        );
        await mouse.moveTo(Offset.zero);
        await frames(tester, 5);
        expect(
          tester.widget<RubberIndicator>(find.byType(RubberIndicator)).active,
          isNull,
        );
      },
    );

    testWidgets('shows the empty message', (tester) async {
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 400,
            child: RubberTable(
              columns: [RubberTableColumn(header: Text('Name'))],
              rows: [],
              empty: Text('Nothing here'),
            ),
          ),
        ),
      );
      await frames(tester);
      expect(find.text('Nothing here'), findsOneWidget);
    });
  });

  group('RubberDataTable', () {
    final payments = [
      for (var i = 0; i < 12; i++)
        (
          id: 'p$i',
          email: 'user$i@example.com',
          amount: 100.0 + (i * 37) % 250,
          status: i.isEven ? 'success' : 'failed',
        ),
    ];
    final copied = <String>[];
    List<
      RubberDataTableColumn<
        ({String id, String email, double amount, String status})
      >
    >
    columns() => [
      RubberDataTableColumn(
        id: 'status',
        label: 'Status',
        cell: (c, r) => Text(r.status),
      ),
      RubberDataTableColumn(
        id: 'email',
        label: 'Email',
        flex: 2,
        sortValue: (r) => r.email,
        cell: (c, r) => Text(r.email),
      ),
      RubberDataTableColumn(
        id: 'amount',
        label: 'Amount',
        alignment: AlignmentDirectional.centerEnd,
        sortValue: (r) => r.amount,
        cell: (c, r) => Text('\$${r.amount.toStringAsFixed(2)}'),
      ),
    ];

    Future<void> pump(
      WidgetTester tester, {
      ValueChanged<List<Object>>? onSelection,
    }) async {
      await tester.binding.setSurfaceSize(const Size(900, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 700,
            child:
                RubberDataTable<
                  ({String id, String email, double amount, String status})
                >(
                  data: payments,
                  columns: columns(),
                  rowId: (r) => r.id,
                  pageSize: 5,
                  filterText: (r) => r.email,
                  filterPlaceholder: 'Filter emails...',
                  onSelectionChanged: onSelection,
                  actions: [
                    RubberDataTableAction(
                      label: 'Copy payment ID',
                      onSelected: (r) => copied.add(r.id),
                    ),
                    RubberDataTableAction(
                      label: 'View customer',
                      separatorBefore: true,
                      onSelected: (_) {},
                    ),
                  ],
                ),
          ),
        ),
      );
      await frames(tester);
    }

    testWidgets('paginates and counts selected rows', (tester) async {
      List<Object> selection = [];
      await pump(tester, onSelection: (s) => selection = s);
      expect(find.text('user0@example.com'), findsOneWidget);
      expect(find.text('user5@example.com'), findsNothing);
      expect(find.text('0 of 12 row(s) selected.'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await frames(tester);
      expect(find.text('user5@example.com'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await frames(tester);
      expect(find.text('user10@example.com'), findsOneWidget);
      // Last page: Next does nothing.
      await tester.tap(find.text('Next'));
      await frames(tester);
      expect(find.text('user10@example.com'), findsOneWidget);
      await tester.tap(find.text('Previous'));
      await frames(tester);
      expect(find.text('user5@example.com'), findsOneWidget);
      // Select the page with the header checkbox, then unselect one row.
      await tester.tap(find.bySemanticsLabel('Select all'));
      await frames(tester);
      expect(find.text('5 of 12 row(s) selected.'), findsOneWidget);
      expect(selection.length, 5);
      await tester.tap(find.bySemanticsLabel('Select row').first);
      await frames(tester);
      expect(find.text('4 of 12 row(s) selected.'), findsOneWidget);
      final header = tester.widget<RubberCheckbox>(
        find
            .ancestor(
              of: find.bySemanticsLabel('Select all'),
              matching: find.byType(RubberCheckbox),
            )
            .first,
      );
      expect(header.value, isNull);
    });

    testWidgets('filters and sorts', (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(EditableText), 'user1');
      await frames(tester);
      // user1, user10, user11
      expect(find.text('user1@example.com'), findsOneWidget);
      expect(find.text('user11@example.com'), findsOneWidget);
      expect(find.text('user0@example.com'), findsNothing);
      expect(find.text('0 of 3 row(s) selected.'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '');
      await frames(tester);
      // Sort by amount ascending, then descending.
      await tester.tap(find.text('Amount'));
      await frames(tester);
      double firstAmount() {
        final texts = tester
            .widgetList<Text>(find.textContaining('\$'))
            .map((t) => t.data!)
            .toList();
        return double.parse(texts.first.substring(1));
      }

      final sorted = payments.map((p) => p.amount).toList()..sort();
      expect(firstAmount(), sorted.first);
      await tester.tap(find.text('Amount'));
      await frames(tester);
      expect(firstAmount(), sorted.last);
    });

    testWidgets('hides columns and runs row actions', (tester) async {
      await pump(tester);
      expect(find.text('Status'), findsOneWidget);
      await tester.tap(find.text('Columns'));
      await frames(tester);
      expect(find.text('Email'), findsNWidgets(2));
      await tester.tap(
        find.descendant(
          of: find.byType(RubberCheckbox),
          matching: find.text('Status'),
        ),
      );
      await frames(tester);
      expect(find.text('success'), findsNothing);
      await tester.tapAt(Offset.zero);
      await frames(tester);
      await tester.tap(find.bySemanticsLabel('Open menu').first);
      await frames(tester);
      expect(find.text('Copy payment ID'), findsOneWidget);
      await tester.tap(find.text('Copy payment ID'));
      await frames(tester);
      expect(copied, ['p0']);
      expect(find.text('Copy payment ID'), findsNothing);
    });
  });
}
