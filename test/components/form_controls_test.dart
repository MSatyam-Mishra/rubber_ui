import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/src/components/input_group.dart';
import 'package:rubber_ui/src/components/input_otp.dart';
import 'package:rubber_ui/src/components/native_select.dart';
import 'package:rubber_ui/src/components/radio_group.dart';
import 'package:rubber_ui/src/components/slider.dart';
import 'package:rubber_ui/src/components/switch.dart';
import 'package:rubber_ui/src/components/textarea.dart';
import 'package:rubber_ui/src/components/toggle.dart';
import 'package:rubber_ui/src/components/toggle_group.dart';
import 'package:rubber_ui/src/foundation/rubber_app.dart';
import 'package:rubber_ui/src/foundation/rubber_icons.dart';
import 'package:rubber_ui/src/foundation/rubber_indicator.dart';
import 'package:rubber_ui/src/foundation/rubber_overlay.dart';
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

/// A host that owns a value and rebuilds when it changes.
class Host<T> extends StatefulWidget {
  const Host({super.key, required this.initial, required this.builder});

  final T initial;
  final Widget Function(T value, ValueChanged<T> set) builder;

  @override
  State<Host<T>> createState() => _HostState<T>();
}

class _HostState<T> extends State<Host<T>> {
  late T value = widget.initial;

  @override
  Widget build(BuildContext context) =>
      widget.builder(value, (v) => setState(() => value = v));
}

void main() {
  // ------------------------------------------------------------------ switch
  group('RubberSwitch', () {
    testWidgets('tapping the switch or its label toggles it', (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        app(
          Host<bool>(
            initial: false,
            builder: (v, set) => RubberSwitch(
              value: v,
              onChanged: (x) {
                changes.add(x);
                set(x);
              },
              label: const Text('Airplane mode'),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(RubberSwitch));
      await frames(tester);
      expect(changes, [true]);
      await tester.tap(find.text('Airplane mode'));
      await frames(tester);
      expect(changes, [true, false]);
    });

    testWidgets('dragging the thumb flicks it on', (tester) async {
      bool? changed;
      await tester.pumpWidget(
        app(RubberSwitch(value: false, onChanged: (v) => changed = v)),
      );
      final rect = tester.getRect(find.byType(RubberSwitch));
      await tester.dragFrom(
        rect.centerLeft + const Offset(8, 0),
        const Offset(40, 0),
      );
      await frames(tester);
      expect(changed, isTrue);
    });

    testWidgets('keyboard toggles and semantics report the state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var value = true;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberSwitch(
              value: value,
              autofocus: true,
              semanticLabel: 'Wi-Fi',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        tester.getSemantics(find.byType(RubberSwitch)),
        isSemantics(hasToggledState: true, isToggled: true, label: 'Wi-Fi'),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await frames(tester);
      expect(value, isFalse);
      expect(
        tester.getSemantics(find.byType(RubberSwitch)),
        isSemantics(hasToggledState: true, isToggled: false),
      );
      handle.dispose();
    });

    testWidgets('disabled switch ignores taps and drags', (tester) async {
      await tester.pumpWidget(
        app(
          const RubberSwitch(value: false, onChanged: null, label: Text('Off')),
        ),
      );
      await tester.tap(find.byType(RubberSwitch));
      await tester.drag(find.byType(RubberSwitch), const Offset(40, 0));
      await frames(tester);
      // Nothing to call; it must simply not throw.
      expect(find.text('Off'), findsOneWidget);
    });
  });

  // ------------------------------------------------------------- radio group
  group('RubberRadioGroup', () {
    const items = [
      RubberRadioGroupItem(value: 'all', label: Text('All new messages')),
      RubberRadioGroupItem(
        value: 'mentions',
        label: Text('Direct messages and mentions'),
      ),
      RubberRadioGroupItem(
        value: 'none',
        label: Text('Nothing'),
        enabled: false,
      ),
      RubberRadioGroupItem(value: 'digest', label: Text('Daily digest')),
    ];

    testWidgets('tapping an option selects it; disabled options do nothing', (
      tester,
    ) async {
      String? value = 'all';
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberRadioGroup<String>(
              items: items,
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      expect(find.byType(RubberIndicator), findsOneWidget);
      await tester.tap(find.text('Direct messages and mentions'));
      await frames(tester);
      expect(value, 'mentions');
      await tester.tap(find.text('Nothing'));
      await frames(tester);
      expect(value, 'mentions');
    });

    testWidgets('arrow keys move the selection and skip disabled options', (
      tester,
    ) async {
      String? value = 'mentions';
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberRadioGroup<String>(
              items: items,
              value: value,
              autofocus: true,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await frames(tester, 4);
      expect(value, 'digest');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await frames(tester, 4);
      expect(value, 'all');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await frames(tester, 4);
      expect(value, 'digest');
      await frames(tester);
    });

    testWidgets('semantics mark the checked radio', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          RubberRadioGroup<String>(
            items: items,
            value: 'all',
            onChanged: (_) {},
          ),
        ),
      );
      expect(
        tester.getSemantics(find.text('All new messages')),
        isSemantics(
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Daily digest')),
        isSemantics(
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: false,
        ),
      );
      handle.dispose();
    });

    testWidgets(
      'a disabled group ignores taps and custom builders get the radio',
      (tester) async {
        await tester.pumpWidget(
          app(
            RubberRadioGroup<String>(
              items: items,
              value: null,
              onChanged: null,
              itemBuilder: (context, item, selected, radio) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [radio, Text('card ${item.value}')],
              ),
            ),
          ),
        );
        expect(find.text('card digest'), findsOneWidget);
        await tester.tap(find.text('card digest'));
        await frames(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(RubberIndicatorTarget), findsNWidgets(items.length));
      },
    );
  });

  // ------------------------------------------------------------------ slider
  group('RubberSlider', () {
    testWidgets('tapping the track jumps there and reports start/end', (
      tester,
    ) async {
      double value = 0.2;
      double? ended;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (context, setState) => RubberSlider(
                value: value,
                onChanged: (v) => setState(() => value = v),
                onChangeEnd: (v) => ended = v,
              ),
            ),
          ),
        ),
      );
      final rect = tester.getRect(find.byType(RubberSlider));
      await tester.tapAt(rect.centerRight - const Offset(2, 0));
      await frames(tester);
      expect(value, closeTo(1, 0.02));
      expect(ended, closeTo(1, 0.02));
    });

    testWidgets('dragging snaps to steps', (tester) async {
      double value = 50;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 320,
            child: StatefulBuilder(
              builder: (context, setState) => RubberSlider(
                value: value,
                min: 0,
                max: 100,
                step: 10,
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        ),
      );
      await tester.drag(find.byType(RubberSlider), const Offset(70, 0));
      await frames(tester);
      expect(value, greaterThan(50));
      expect(value % 10, 0);
    });

    testWidgets('keyboard nudges, pages and jumps to the ends', (tester) async {
      final handle = tester.ensureSemantics();
      double value = 40;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (context, setState) => RubberSlider(
                value: value,
                max: 100,
                step: 1,
                autofocus: true,
                semanticLabel: 'Volume',
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(value, 41);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      expect(value, 31);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(value, 100);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(value, 0);
      await frames(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Volume')),
        isSemantics(
          isSlider: true,
          value: '0',
          increasedValue: '1',
          hasIncreaseAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('disabled slider does not change', (tester) async {
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 300,
            child: RubberSlider(value: 0.5, onChanged: null),
          ),
        ),
      );
      final rect = tester.getRect(find.byType(RubberSlider));
      await tester.tapAt(rect.centerRight - const Offset(2, 0));
      await tester.drag(find.byType(RubberSlider), const Offset(-100, 0));
      await frames(tester);
      expect(find.byType(RubberSlider), findsOneWidget);
    });

    testWidgets('range thumbs move independently and never cross', (
      tester,
    ) async {
      RubberSliderRangeValues values = (start: 20, end: 60);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (context, setState) => RubberSliderRange(
                values: values,
                max: 100,
                step: 5,
                onChanged: (v) => setState(() => values = v),
              ),
            ),
          ),
        ),
      );
      final rect = tester.getRect(find.byType(RubberSliderRange));
      // Tap near the right end: the end thumb is closest.
      await tester.tapAt(rect.centerRight - const Offset(2, 0));
      await frames(tester);
      expect(values.start, 20);
      expect(values.end, 100);
      // Tap near the left end: the start thumb moves.
      await tester.tapAt(rect.centerLeft + const Offset(2, 0));
      await frames(tester);
      expect(values.start, 0);
      expect(values.end, 100);
      // Keyboard on the start thumb cannot pass the end thumb.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await frames(tester);
      expect(values.start, 100);
      expect(values.end, 100);
    });

    testWidgets('vertical slider increases upwards', (tester) async {
      double value = 0.5;
      await tester.pumpWidget(
        app(
          SizedBox(
            height: 220,
            child: StatefulBuilder(
              builder: (context, setState) => RubberSlider(
                value: value,
                axis: Axis.vertical,
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        ),
      );
      await tester.drag(find.byType(RubberSlider), const Offset(0, -60));
      await frames(tester);
      expect(value, greaterThan(0.5));
    });
  });

  // ------------------------------------------------------------------ toggle
  group('RubberToggle', () {
    testWidgets('tap and keyboard toggle; disabled does nothing', (
      tester,
    ) async {
      var bold = false;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RubberToggle(
                  pressed: bold,
                  autofocus: true,
                  icon: const RubberIcon(RubberIcons.bold),
                  semanticLabel: 'Bold',
                  onPressedChanged: (v) => setState(() => bold = v),
                ),
                RubberToggle(
                  pressed: false,
                  onPressedChanged: null,
                  label: const Text('Off'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Bold'));
      await frames(tester);
      expect(bold, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(bold, isFalse);
      await tester.tap(find.text('Off'));
      await frames(tester);
      expect(bold, isFalse);
      expect(tester.takeException(), isNull);
    });
  });

  // ------------------------------------------------------------ toggle group
  group('RubberToggleGroup', () {
    const items = [
      RubberToggleGroupItem(value: 'left', label: Text('Left')),
      RubberToggleGroupItem(value: 'center', label: Text('Center')),
      RubberToggleGroupItem(value: 'right', label: Text('Right')),
    ];

    testWidgets(
      'single mode keeps at most one item on, with one sliding blob',
      (tester) async {
        Set<String> value = {'left'};
        await tester.pumpWidget(
          app(
            StatefulBuilder(
              builder: (context, setState) => RubberToggleGroup<String>(
                items: items,
                value: value,
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        );
        expect(find.byType(RubberIndicator), findsOneWidget);
        await tester.tap(find.text('Right'));
        await frames(tester);
        expect(value, {'right'});
        await tester.tap(find.text('Right'));
        await frames(tester);
        expect(value, isEmpty);
      },
    );

    testWidgets('single mode can forbid an empty selection', (tester) async {
      Set<String> value = {'center'};
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberToggleGroup<String>(
              items: items,
              value: value,
              allowEmpty: false,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Center'));
      await frames(tester);
      expect(value, {'center'});
    });

    testWidgets('multiple mode toggles items independently', (tester) async {
      Set<String> value = {};
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberToggleGroup<String>(
              type: RubberToggleGroupType.multiple,
              items: const [
                RubberToggleGroupItem(
                  value: 'b',
                  icon: RubberIcon(RubberIcons.bold),
                  semanticLabel: 'Bold',
                ),
                RubberToggleGroupItem(
                  value: 'i',
                  icon: RubberIcon(RubberIcons.italic),
                  semanticLabel: 'Italic',
                ),
                RubberToggleGroupItem(
                  value: 'u',
                  icon: RubberIcon(RubberIcons.underline),
                  semanticLabel: 'Underline',
                  enabled: false,
                ),
              ],
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      expect(find.byType(RubberIndicator), findsNothing);
      await tester.tap(find.bySemanticsLabel('Bold'));
      await frames(tester, 6);
      await tester.tap(find.bySemanticsLabel('Italic'));
      await frames(tester, 6);
      expect(value, {'b', 'i'});
      await tester.tap(find.bySemanticsLabel('Bold'));
      await frames(tester, 6);
      expect(value, {'i'});
      await tester.tap(find.bySemanticsLabel('Underline'));
      await frames(tester);
      expect(value, {'i'});
    });

    testWidgets('arrow keys move focus between items, Space toggles', (
      tester,
    ) async {
      Set<String> value = {'left'};
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberToggleGroup<String>(
              items: items,
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await frames(tester);
      expect(value, {'right'});
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await frames(tester);
      expect(value, {'left'});
    });

    testWidgets('a disabled group does nothing', (tester) async {
      await tester.pumpWidget(
        app(
          RubberToggleGroup<String>(
            items: items,
            value: const {'left'},
            onChanged: null,
          ),
        ),
      );
      await tester.tap(find.text('Right'));
      await frames(tester);
      expect(find.text('Right'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------- textarea
  group('RubberTextarea', () {
    testWidgets('shows a counter and enforces the limit', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? changed;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 320,
            child: RubberTextarea(
              controller: controller,
              placeholder: 'Type your message here.',
              maxLength: 10,
              onChanged: (v) => changed = v,
            ),
          ),
        ),
      );
      expect(find.text('0/10'), findsOneWidget);
      expect(find.text('Type your message here.'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'Hello');
      await frames(tester, 4);
      expect(find.text('5/10'), findsOneWidget);
      expect(changed, 'Hello');
      await tester.enterText(find.byType(EditableText), 'Hello rubber world');
      await frames(tester);
      expect(controller.text, 'Hello rubb');
      expect(find.text('10/10'), findsOneWidget);
    });

    testWidgets('grows with its text up to maxLines', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 320,
            child: RubberTextarea(controller: controller, maxLines: 5),
          ),
        ),
      );
      final empty = tester.getSize(find.byType(RubberTextarea)).height;
      await tester.enterText(find.byType(EditableText), 'a\nb\nc\nd');
      await frames(tester, 4);
      final four = tester.getSize(find.byType(RubberTextarea)).height;
      expect(four, greaterThan(empty));
      await tester.enterText(
        find.byType(EditableText),
        '1\n2\n3\n4\n5\n6\n7\n8',
      );
      await frames(tester, 4);
      final capped = tester.getSize(find.byType(RubberTextarea)).height;
      await tester.enterText(
        find.byType(EditableText),
        '1\n2\n3\n4\n5\n6\n7\n8\n9\n10',
      );
      await frames(tester, 4);
      expect(tester.getSize(find.byType(RubberTextarea)).height, capped);
    });

    testWidgets('disabled textarea cannot be edited', (tester) async {
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 300,
            child: RubberTextarea(enabled: false, placeholder: 'Nope'),
          ),
        ),
      );
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.readOnly, isTrue);
    });
  });

  // --------------------------------------------------------------- input otp
  group('RubberInputOtp', () {
    testWidgets('fills slots with digits only and completes', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? completed;
      final changes = <String>[];
      await tester.pumpWidget(
        app(
          RubberInputOtp(
            controller: controller,
            groups: const [3, 3],
            onChanged: changes.add,
            onCompleted: (v) => completed = v,
          ),
        ),
      );
      await tester.tap(find.byType(RubberInputOtp));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), '12a3');
      await frames(tester, 6);
      expect(controller.text, '123');
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(completed, isNull);
      await tester.enterText(find.byType(EditableText), '1234');
      await frames(tester, 4);
      // Typing past the last slot is ignored.
      await tester.enterText(find.byType(EditableText), '1234567');
      await frames(tester);
      expect(controller.text, '123456');
      expect(completed, '123456');
      expect(changes.last, '123456');
    });

    testWidgets('a pasted code replaces what was typed', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(RubberInputOtp(controller: controller, length: 4)),
      );
      await tester.tap(find.byType(RubberInputOtp));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), '12');
      await tester.pump();
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '12 98-76',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      await frames(tester);
      expect(controller.text, '9876');
      // Backspace removes the last character.
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '987',
          selection: TextSelection.collapsed(offset: 3),
        ),
      );
      await frames(tester);
      expect(controller.text, '987');
    });

    testWidgets('alphanumeric codes and obscured slots', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          RubberInputOtp(
            controller: controller,
            alphanumeric: true,
            obscureText: true,
          ),
        ),
      );
      await tester.tap(find.byType(RubberInputOtp));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), 'ab-12');
      await frames(tester);
      expect(controller.text, 'ab12');
      expect(find.text('a'), findsNothing);
    });

    testWidgets('invalid shakes and disabled ignores input', (tester) async {
      await tester.pumpWidget(app(const RubberInputOtp(length: 4)));
      await tester.pumpWidget(
        app(const RubberInputOtp(length: 4, invalid: true)),
      );
      await frames(tester);
      await tester.pumpWidget(
        app(const RubberInputOtp(length: 4, enabled: false)),
      );
      await tester.tap(find.byType(RubberInputOtp));
      await frames(tester);
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.readOnly, isTrue);
      expect(editable.focusNode.hasFocus, isFalse);
    });
  });

  // ------------------------------------------------------------- input group
  group('RubberInputGroup', () {
    testWidgets('renders addons, edits text and presses inline buttons', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var sent = 0;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 360,
            child: RubberInputGroup(
              controller: controller,
              placeholder: 'example.com',
              addons: [
                const RubberInputGroupAddon(
                  child: RubberInputGroupText('https://'),
                ),
                const RubberInputGroupAddon(
                  align: RubberInputGroupAlign.inlineEnd,
                  child: RubberInputGroupText('.com'),
                ),
                RubberInputGroupAddon(
                  align: RubberInputGroupAlign.inlineEnd,
                  child: RubberInputGroupButton.icon(
                    icon: const RubberIcon(RubberIcons.arrowUp),
                    semanticLabel: 'Send',
                    onPressed: () => sent++,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('https://'), findsOneWidget);
      expect(find.text('.com'), findsOneWidget);
      expect(find.text('example.com'), findsOneWidget);
      await tester.tap(find.text('https://'));
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.enterText(find.byType(EditableText), 'rubber');
      await frames(tester, 4);
      expect(controller.text, 'rubber');
      expect(find.text('example.com'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Send'));
      await frames(tester);
      expect(sent, 1);
    });

    testWidgets('block addons sit above and below a multi-line field', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 360,
            child: RubberInputGroup(
              maxLines: null,
              minLines: 3,
              placeholder: 'Ask anything',
              addons: [
                const RubberInputGroupAddon(
                  align: RubberInputGroupAlign.blockStart,
                  child: Text('Header'),
                ),
                RubberInputGroupAddon(
                  align: RubberInputGroupAlign.blockEnd,
                  child: Row(
                    children: [
                      RubberInputGroupButton(
                        onPressed: () {},
                        child: const Text('Auto'),
                      ),
                      const Spacer(),
                      const Text('52% used'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final header = tester.getRect(find.text('Header'));
      final field = tester.getRect(find.byType(EditableText));
      final footer = tester.getRect(find.text('Auto'));
      expect(header.bottom, lessThanOrEqualTo(field.top));
      expect(footer.top, greaterThanOrEqualTo(field.bottom));
    });

    testWidgets('disabled group is read-only', (tester) async {
      await tester.pumpWidget(
        app(
          const SizedBox(width: 300, child: RubberInputGroup(enabled: false)),
        ),
      );
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).readOnly,
        isTrue,
      );
    });
  });

  // ----------------------------------------------------------- native select
  group('RubberNativeSelect', () {
    const fruits = <RubberNativeSelectEntry<String>>[
      RubberNativeSelectOption(value: 'apple', label: 'Apple'),
      RubberNativeSelectOption(value: 'banana', label: 'Banana'),
      RubberNativeSelectOption(
        value: 'cherry',
        label: 'Cherry',
        enabled: false,
      ),
      RubberNativeSelectGroup(
        label: 'Citrus',
        options: [
          RubberNativeSelectOption(value: 'lemon', label: 'Lemon'),
          RubberNativeSelectOption(value: 'lime', label: 'Lime'),
        ],
      ),
    ];

    Finder inPanel(String text) => find.descendant(
      of: find.byType(RubberPanel),
      matching: find.text(text),
    );

    testWidgets('opens on tap, picks an option and closes', (tester) async {
      String? value;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberNativeSelect<String>(
              items: fruits,
              value: value,
              placeholder: 'Pick a fruit',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      expect(find.byType(RubberPanel), findsNothing);
      await tester.tap(find.byType(RubberNativeSelect<String>));
      await frames(tester);
      expect(find.byType(RubberPanel), findsOneWidget);
      expect(inPanel('Citrus'), findsOneWidget);
      // Disabled options cannot be picked.
      await tester.tap(inPanel('Cherry'));
      await frames(tester);
      expect(value, isNull);
      expect(find.byType(RubberPanel), findsOneWidget);
      await tester.tap(inPanel('Lemon'));
      await frames(tester);
      expect(value, 'lemon');
      expect(find.byType(RubberPanel), findsNothing);
    });

    testWidgets('arrow keys on the closed trigger change the value', (
      tester,
    ) async {
      String? value = 'apple';
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberNativeSelect<String>(
              items: fruits,
              value: value,
              autofocus: true,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(value, 'banana');
      // Skips the disabled cherry.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(value, 'lemon');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(value, 'banana');
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(value, 'lime');
      expect(find.byType(RubberPanel), findsNothing);
      await frames(tester);
    });

    testWidgets(
      'Enter opens; arrows move the highlight; Enter picks; Escape closes',
      (tester) async {
        String? value = 'banana';
        await tester.pumpWidget(
          app(
            StatefulBuilder(
              builder: (context, setState) => RubberNativeSelect<String>(
                items: fruits,
                value: value,
                autofocus: true,
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await frames(tester);
        expect(find.byType(RubberPanel), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await frames(tester);
        expect(value, 'lemon');
        expect(find.byType(RubberPanel), findsNothing);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await frames(tester);
        expect(find.byType(RubberPanel), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await frames(tester);
        expect(find.byType(RubberPanel), findsNothing);
        expect(value, 'lemon');
      },
    );

    testWidgets('closes on an outside tap; disabled select does not open', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberNativeSelect<String>(
                items: fruits,
                value: 'apple',
                onChanged: (_) {},
              ),
              const SizedBox(height: 300),
              const RubberNativeSelect<String>(
                items: fruits,
                value: 'lime',
                onChanged: null,
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.byType(RubberNativeSelect<String>).first);
      await frames(tester);
      expect(find.byType(RubberPanel), findsOneWidget);
      await tester.tapAt(const Offset(700, 560));
      await frames(tester);
      expect(find.byType(RubberPanel), findsNothing);
      await tester.tap(find.byType(RubberNativeSelect<String>).last);
      await frames(tester);
      expect(find.byType(RubberPanel), findsNothing);
    });
  });
}
