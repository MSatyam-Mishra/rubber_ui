import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slime_ui/src/components/button.dart';
import 'package:slime_ui/src/components/checkbox.dart';
import 'package:slime_ui/src/components/input.dart';
import 'package:slime_ui/src/components/kbd.dart';
import 'package:slime_ui/src/components/label.dart';
import 'package:slime_ui/src/components/popover.dart';
import 'package:slime_ui/src/components/separator.dart';
import 'package:slime_ui/src/components/spinner.dart';
import 'package:slime_ui/src/foundation/slime_app.dart';
import 'package:slime_ui/src/foundation/slime_body.dart';
import 'package:slime_ui/src/foundation/slime_indicator.dart';
import 'package:slime_ui/src/foundation/slime_overlay.dart';
import 'package:slime_ui/src/foundation/slime_theme.dart';

Widget _app(Widget child) => SlimeApp(
      theme: SlimeThemeData.light(alive: false),
      home: Align(alignment: Alignment.topLeft, child: Padding(padding: const EdgeInsets.all(40), child: child)),
    );

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('button presses, disables and shows a spinner while loading', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SlimeButton(onPressed: () => taps++, child: const Text('Go')),
        const SlimeButton(onPressed: null, child: Text('Off')),
        SlimeButton(loading: true, onPressed: () => taps++, child: const Text('Busy')),
        SlimeButton(variant: SlimeButtonVariant.link, onPressed: () => taps++, child: const Text('Link')),
      ],
    )));
    await tester.tap(find.text('Go'));
    await tester.tap(find.text('Off'));
    await tester.tap(find.text('Busy'));
    await tester.tap(find.text('Link'));
    await tester.pump(const Duration(seconds: 1));
    expect(taps, 2);
    expect(find.byType(SlimeSpinner), findsOneWidget);
  });

  testWidgets('button activates with the keyboard', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(SlimeButton(autofocus: true, onPressed: () => taps++, child: const Text('Go'))));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));
    expect(taps, 1);
  });

  testWidgets('input accepts text, shows placeholder and reports changes', (tester) async {
    final controller = TextEditingController();
    String? changed;
    await tester.pumpWidget(_app(SizedBox(
      width: 300,
      child: SlimeInput(controller: controller, placeholder: 'Email', onChanged: (v) => changed = v),
    )));
    expect(find.text('Email'), findsOneWidget);
    await tester.tap(find.byType(SlimeInput));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), 'duck@pond.io');
    await tester.pump(const Duration(seconds: 1));
    expect(controller.text, 'duck@pond.io');
    expect(changed, 'duck@pond.io');
    expect(find.text('Email'), findsNothing);
  });

  testWidgets('label focuses its field', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(_app(Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SlimeLabel('Name', focusNode: focus),
        SizedBox(width: 200, child: SlimeInput(focusNode: focus)),
      ],
    )));
    await tester.tap(find.text('Name'));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('checkbox toggles and cycles through indeterminate', (tester) async {
    bool? value = false;
    await tester.pumpWidget(_app(StatefulBuilder(
      builder: (context, setState) => SlimeCheckbox(
        value: value,
        tristate: true,
        label: const Text('Terms'),
        onChanged: (v) => setState(() => value = v),
      ),
    )));
    await tester.tap(find.text('Terms'));
    await tester.pump(const Duration(seconds: 1));
    expect(value, isTrue);
    await tester.tap(find.text('Terms'));
    await tester.pump(const Duration(seconds: 1));
    expect(value, isNull);
    await tester.tap(find.text('Terms'));
    await tester.pump(const Duration(seconds: 1));
    expect(value, isFalse);
  });

  testWidgets('popover opens, closes on Escape and on outside tap', (tester) async {
    await tester.pumpWidget(_app(SlimePopover(
      builder: (context, controller) => SlimeButton(onPressed: controller.toggle, child: const Text('Open')),
      content: const Text('Inside'),
    )));
    expect(find.text('Inside'), findsNothing);
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Inside'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _frames(tester);
    expect(find.text('Inside'), findsNothing);

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Inside'), findsOneWidget);
    await tester.tapAt(const Offset(700, 500));
    await _frames(tester);
    expect(find.text('Inside'), findsNothing);
  });

  test('placement flips when there is no room below', () {
    final p = SlimePlacement.compute(
      anchor: const Rect.fromLTWH(100, 560, 80, 30),
      panel: const Size(200, 120),
      overlay: const Size(800, 600),
    );
    expect(p.side, SlimeSide.top);
    expect(p.offset.dy, lessThan(560));
    final q = SlimePlacement.compute(
      anchor: const Rect.fromLTWH(760, 20, 30, 30),
      panel: const Size(200, 120),
      overlay: const Size(800, 600),
    );
    expect(q.side, SlimeSide.bottom);
    expect(q.offset.dx + 200, lessThanOrEqualTo(792));
  });

  testWidgets('indicator slides to the active target', (tester) async {
    Object active = 'a';
    late StateSetter set;
    await tester.pumpWidget(_app(StatefulBuilder(builder: (context, setState) {
      set = setState;
      return SlimeIndicator(
        active: active,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SlimeIndicatorTarget(id: 'a', child: SizedBox(width: 80, height: 30)),
            SlimeIndicatorTarget(id: 'b', child: SizedBox(width: 120, height: 30)),
          ],
        ),
      );
    })));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final blob = find.descendant(of: find.byType(SlimeIndicator), matching: find.byType(SlimeBody));
    final a = tester.getRect(find.byType(SlimeIndicatorTarget).first);
    final b = tester.getRect(find.byType(SlimeIndicatorTarget).last);
    expect(tester.getRect(blob).left, moreOrLessEquals(a.left, epsilon: 0.5));
    set(() => active = 'b');
    var widest = 0.0;
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      widest = widest > tester.getRect(blob).width ? widest : tester.getRect(blob).width;
    }
    expect(widest, greaterThan(b.width + 10), reason: 'the blob stretches while it travels');
    expect(tester.getRect(blob).left, moreOrLessEquals(b.left, epsilon: 0.5));
    expect(tester.getRect(blob).width, moreOrLessEquals(b.width, epsilon: 0.5));
  });

  testWidgets('kbd, separator and spinner render', (tester) async {
    await tester.pumpWidget(_app(SizedBox(
      width: 300,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SlimeKbdGroup.keys(const ['Ctrl', 'K']),
          const SlimeSeparator(label: Text('OR')),
          const SlimeSpinner(),
          const SlimeSpinner(style: SlimeSpinnerStyle.dots),
        ],
      ),
    )));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ctrl'), findsOneWidget);
    expect(find.text('OR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
