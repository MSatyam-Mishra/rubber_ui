import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/src/components/button.dart';
import 'package:rubber_ui/src/components/combobox.dart';
import 'package:rubber_ui/src/components/command.dart';
import 'package:rubber_ui/src/components/hover_card.dart';
import 'package:rubber_ui/src/components/select.dart';
import 'package:rubber_ui/src/components/tooltip.dart';
import 'package:rubber_ui/src/foundation/rubber_app.dart';
import 'package:rubber_ui/src/foundation/rubber_body.dart';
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

Future<TestGesture> mouseAt(WidgetTester tester, Offset position) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: position);
  addTearDown(mouse.removePointer);
  await tester.pump();
  return mouse;
}

/// The rect of the highlight blob inside the open list.
Rect blobRect(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(RubberIndicator),
        matching: find.byType(RubberBody),
      )
      .first,
);

const _fruits = <RubberSelectEntry<String>>[
  RubberSelectGroup(
    label: 'Fruits',
    items: [
      RubberSelectItem(value: 'apple', label: 'Apple'),
      RubberSelectItem(value: 'banana', label: 'Banana'),
      RubberSelectItem(value: 'blueberry', label: 'Blueberry'),
      RubberSelectItem(value: 'grapes', label: 'Grapes', enabled: false),
      RubberSelectItem(value: 'pineapple', label: 'Pineapple'),
    ],
  ),
  RubberSelectSeparator(),
  RubberSelectItem(value: 'tomato', label: 'Tomato'),
];

void main() {
  group('RubberTooltip', () {
    testWidgets(
      'shows after hovering for the wait duration and hides on exit',
      (tester) async {
        await tester.pumpWidget(
          app(
            const Padding(
              padding: EdgeInsets.only(top: 120),
              child: RubberTooltip(
                message: 'Add to library',
                child: SizedBox(width: 60, height: 40),
              ),
            ),
          ),
        );
        final mouse = await mouseAt(tester, const Offset(400, 400));
        await mouse.moveTo(tester.getCenter(find.byType(SizedBox).last));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text('Add to library'),
          findsNothing,
          reason: 'still waiting',
        );
        await tester.pump(const Duration(milliseconds: 300));
        await frames(tester);
        expect(find.text('Add to library'), findsOneWidget);

        // The bubble sits above the trigger (side: top).
        final bubble = tester.getRect(find.text('Add to library'));
        expect(
          bubble.bottom,
          lessThan(tester.getRect(find.byType(SizedBox).last).top),
        );

        await mouse.moveTo(const Offset(700, 500));
        await frames(tester);
        expect(find.text('Add to library'), findsNothing);
      },
    );

    testWidgets('exposes the message as a semantic tooltip', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          RubberTooltip(
            message: 'Settings',
            child: RubberButton.icon(
              icon: const RubberIcon(RubberIcons.settings),
              semanticLabel: 'Open settings',
              onPressed: () {},
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(RubberButton)),
        matchesSemantics(
          tooltip: 'Settings',
          isButton: true,
          label: 'Open settings',
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('shows on keyboard focus, hides on blur and on Escape', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RubberTooltip(
                message: 'Bold',
                child: RubberButton(onPressed: () {}, child: const Text('B')),
              ),
              RubberButton(onPressed: () {}, child: const Text('Other')),
            ],
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await frames(tester);
      expect(find.text('Bold'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.text('Bold'), findsNothing);

      // Shift+Tab back onto it shows it again; moving focus away hides it.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await frames(tester);
      expect(find.text('Bold'), findsNothing);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await frames(tester);
      expect(find.text('Bold'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await frames(tester);
      expect(find.text('Bold'), findsNothing);
    });

    testWidgets('long-press on touch shows it, and it hides after release', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const RubberTooltip(
            message: 'Touch tip',
            showDuration: Duration(milliseconds: 400),
            child: SizedBox(width: 80, height: 40),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(SizedBox).last),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await frames(tester, 6);
      expect(find.text('Touch tip'), findsOneWidget);
      await gesture.up();
      await frames(tester, 20);
      expect(find.text('Touch tip'), findsNothing);
    });

    testWidgets('a disabled tooltip never shows; any pointer down hides', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RubberTooltip(
                message: 'Off',
                enabled: false,
                child: SizedBox(width: 60, height: 40),
              ),
              SizedBox(height: 30),
              RubberTooltip(
                message: 'On',
                waitDuration: Duration.zero,
                child: SizedBox(width: 60, height: 40),
              ),
            ],
          ),
        ),
      );
      final boxes = find.byWidgetPredicate(
        (w) => w is SizedBox && w.width == 60,
      );
      final mouse = await mouseAt(tester, const Offset(500, 500));
      await mouse.moveTo(tester.getCenter(boxes.first));
      await frames(tester);
      expect(find.text('Off'), findsNothing);
      await mouse.moveTo(tester.getCenter(boxes.last));
      await frames(tester);
      expect(find.text('On'), findsOneWidget);
      await mouse.down(tester.getCenter(boxes.last));
      await frames(tester);
      expect(find.text('On'), findsNothing);
      await mouse.up();
    });
  });

  group('RubberHoverCard', () {
    testWidgets(
      'opens after the delay, survives the trip to the card, closes after leaving',
      (tester) async {
        final changes = <bool>[];
        await tester.pumpWidget(
          app(
            RubberHoverCard(
              onOpenChanged: changes.add,
              content: const SizedBox(
                width: 200,
                height: 80,
                child: Text('Profile card'),
              ),
              child: const SizedBox(
                width: 100,
                height: 30,
                child: Text('@flutterdev'),
              ),
            ),
          ),
        );
        final trigger = tester.getCenter(find.text('@flutterdev'));
        final mouse = await mouseAt(tester, const Offset(700, 560));
        await mouse.moveTo(trigger);
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Profile card'), findsNothing);
        await tester.pump(const Duration(milliseconds: 300));
        await frames(tester);
        expect(find.text('Profile card'), findsOneWidget);
        expect(changes, [true]);

        // Leave the trigger for the card: it stays open.
        await mouse.moveTo(tester.getCenter(find.text('Profile card')));
        await frames(tester, 12);
        expect(find.text('Profile card'), findsOneWidget);

        // Leave both: it closes after the close delay.
        await mouse.moveTo(const Offset(700, 560));
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.text('Profile card'), findsOneWidget);
        await frames(tester);
        expect(find.text('Profile card'), findsNothing);
        expect(changes, [true, false]);
      },
    );

    testWidgets('a quick pass over the trigger does not open it', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const RubberHoverCard(
            content: Text('Card'),
            child: SizedBox(width: 100, height: 30, child: Text('Link')),
          ),
        ),
      );
      final mouse = await mouseAt(tester, const Offset(700, 560));
      await mouse.moveTo(tester.getCenter(find.text('Link')));
      await tester.pump(const Duration(milliseconds: 200));
      await mouse.moveTo(const Offset(700, 560));
      await frames(tester);
      expect(find.text('Card'), findsNothing);
    });
  });

  group('RubberSelect', () {
    testWidgets('opens on tap, shows groups, picks with a tap and closes', (
      tester,
    ) async {
      String? value;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberSelect<String>(
              items: _fruits,
              value: value,
              placeholder: 'Select a fruit',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      expect(find.text('Select a fruit'), findsOneWidget);
      await tester.tap(find.text('Select a fruit'));
      await frames(tester);
      expect(find.text('Fruits'), findsOneWidget);
      expect(find.text('Banana'), findsOneWidget);
      // The panel is at least as wide as the trigger.
      expect(
        tester.getSize(find.byType(RubberPanel)).width,
        greaterThanOrEqualTo(180),
      );

      await tester.tap(find.text('Banana'));
      await frames(tester);
      expect(value, 'banana');
      expect(find.text('Fruits'), findsNothing);
      expect(
        find.text('Banana'),
        findsOneWidget,
        reason: 'the trigger shows the selection',
      );

      // Reopen: the selected item has a check and the blob sits on it.
      await tester.tap(find.text('Banana'));
      await frames(tester, 30);
      expect(
        find.byWidgetPredicate(
          (w) => w is RubberIcon && w.icon == RubberIcons.check,
        ),
        findsOneWidget,
      );
      final row = tester.getRect(find.text('Banana').last);
      final blob = blobRect(tester);
      expect(blob.top, lessThanOrEqualTo(row.top));
      expect(blob.bottom, greaterThanOrEqualTo(row.bottom));
      await tester.tapAt(const Offset(750, 580));
      await frames(tester);
      expect(find.text('Fruits'), findsNothing);
    });

    testWidgets('disabled items cannot be picked', (tester) async {
      String? value;
      await tester.pumpWidget(
        app(RubberSelect<String>(items: _fruits, onChanged: (v) => value = v)),
      );
      await tester.tap(find.byType(RubberSelect<String>));
      await frames(tester);
      await tester.tap(find.text('Grapes'));
      await frames(tester);
      expect(value, isNull);
      expect(find.text('Fruits'), findsOneWidget, reason: 'still open');
    });

    testWidgets(
      'keyboard: open, move past disabled items, pick, Escape, type-ahead',
      (tester) async {
        String? value = 'blueberry';
        await tester.pumpWidget(
          app(
            StatefulBuilder(
              builder: (context, setState) => RubberSelect<String>(
                items: _fruits,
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
        expect(find.text('Fruits'), findsOneWidget);
        // Blueberry -> (Grapes is disabled) -> Pineapple.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await frames(tester);
        expect(value, 'pineapple');
        expect(find.text('Fruits'), findsNothing);

        // Escape closes without changing anything.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await frames(tester);
        expect(find.text('Fruits'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await frames(tester);
        expect(find.text('Fruits'), findsNothing);
        expect(value, 'pineapple');

        // Type-ahead on the closed trigger selects directly; repeating a
        // letter cycles through the matches.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
        await tester.pump();
        expect(value, 'banana');
        await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
        await tester.pump();
        expect(value, 'blueberry');
        await frames(tester);

        // Type-ahead while open moves the highlight; Enter picks it.
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await frames(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await frames(tester);
        expect(value, 'tomato');
      },
    );

    testWidgets('a disabled select does not open', (tester) async {
      await tester.pumpWidget(
        app(
          RubberSelect<String>(
            items: _fruits,
            enabled: false,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.tap(find.byType(RubberSelect<String>));
      await frames(tester);
      expect(find.text('Fruits'), findsNothing);
      await tester.pumpWidget(app(const RubberSelect<String>(items: _fruits)));
      await tester.tap(find.byType(RubberSelect<String>));
      await frames(tester);
      expect(find.text('Fruits'), findsNothing);
    });

    testWidgets('long lists scroll the highlighted item into view', (
      tester,
    ) async {
      String? value = 'item 39';
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberSelect<String>(
              items: [
                for (var i = 0; i < 40; i++)
                  RubberSelectItem(value: 'item $i', label: 'Item $i'),
              ],
              value: value,
              maxHeight: 200,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(RubberSelect<String>));
      await frames(tester, 30);
      // The selected (last) item was scrolled into view.
      final panel = tester.getRect(find.byType(RubberPanel));
      final last = tester.getRect(find.text('Item 39').last);
      expect(panel.contains(last.center), isTrue);
      await tester.tap(find.text('Item 39').last);
      await frames(tester);
      expect(value, 'item 39');
    });
  });

  group('RubberCommand', () {
    List<RubberCommandEntry> entries(List<String> log) => [
      RubberCommandGroup(
        heading: 'Suggestions',
        items: [
          RubberCommandItem(
            label: 'Calendar',
            onSelected: () => log.add('calendar'),
          ),
          RubberCommandItem(
            label: 'Search Emoji',
            keywords: const ['smile'],
            onSelected: () => log.add('emoji'),
          ),
          RubberCommandItem(
            label: 'Calculator',
            enabled: false,
            onSelected: () => log.add('calculator'),
          ),
        ],
      ),
      const RubberCommandSeparator(),
      RubberCommandGroup(
        heading: 'Settings',
        items: [
          RubberCommandItem(
            label: 'Profile',
            onSelected: () => log.add('profile'),
          ),
          RubberCommandItem(
            label: 'Billing',
            onSelected: () => log.add('billing'),
          ),
          RubberCommandItem(
            label: 'Settings',
            onSelected: () => log.add('settings'),
          ),
        ],
      ),
    ];

    testWidgets(
      'filters by label and keywords, hides empty groups, shows the empty state',
      (tester) async {
        final log = <String>[];
        await tester.pumpWidget(
          app(
            SizedBox(width: 420, child: RubberCommand(children: entries(log))),
          ),
        );
        await tester.pump();
        expect(find.text('Suggestions'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        await tester.enterText(find.byType(EditableText), 'bil');
        await frames(tester, 4);
        expect(find.text('Billing'), findsOneWidget);
        expect(find.text('Calendar'), findsNothing);
        expect(
          find.text('Suggestions'),
          findsNothing,
          reason: 'empty groups disappear',
        );

        await tester.enterText(find.byType(EditableText), 'SMILE');
        await frames(tester, 4);
        expect(
          find.text('Search Emoji'),
          findsOneWidget,
          reason: 'keywords match, case-insensitively',
        );

        await tester.enterText(find.byType(EditableText), 'clndr');
        await frames(tester, 4);
        expect(find.text('Calendar'), findsOneWidget, reason: 'fuzzy match');

        await tester.enterText(find.byType(EditableText), 'zzz');
        await frames(tester, 4);
        expect(find.text('No results found.'), findsOneWidget);
      },
    );

    testWidgets(
      'arrow keys move the highlight (skipping disabled items), Enter runs',
      (tester) async {
        final log = <String>[];
        await tester.pumpWidget(
          app(
            SizedBox(
              width: 420,
              child: RubberCommand(autofocus: true, children: entries(log)),
            ),
          ),
        );
        await frames(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown); // Search Emoji
        await tester.sendKeyEvent(
          LogicalKeyboardKey.arrowDown,
        ); // Profile (Calculator disabled)
        await frames(tester);
        final blob = blobRect(tester);
        final profile = tester.getRect(find.text('Profile'));
        expect(blob.top, lessThanOrEqualTo(profile.top));
        expect(blob.bottom, greaterThanOrEqualTo(profile.bottom));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(log, ['profile']);

        // Typing re-highlights the best match.
        await tester.enterText(find.byType(EditableText), 'set');
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(log, ['profile', 'settings']);

        await tester.tap(find.text('Settings').last);
        await tester.pump();
        expect(log, ['profile', 'settings', 'settings']);
        await frames(tester);
      },
    );

    testWidgets('clicking runs items; disabled items do nothing', (
      tester,
    ) async {
      final log = <String>[];
      await tester.pumpWidget(
        app(SizedBox(width: 420, child: RubberCommand(children: entries(log)))),
      );
      await tester.pump();
      await tester.tap(find.text('Calculator'));
      await tester.tap(find.text('Billing'));
      await frames(tester);
      expect(log, ['billing']);
    });

    testWidgets(
      'dialog opens, runs the picked command after closing, closes on Escape',
      (tester) async {
        final log = <String>[];
        await tester.pumpWidget(
          app(
            Builder(
              builder: (context) => RubberButton(
                onPressed: () => showRubberCommandDialog(
                  context: context,
                  children: entries(log),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await frames(tester);
        expect(find.text('Suggestions'), findsOneWidget);
        await tester.enterText(find.byType(EditableText), 'emoji');
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await frames(tester);
        expect(log, ['emoji']);
        expect(find.text('Suggestions'), findsNothing);

        await tester.tap(find.text('Open'));
        await frames(tester);
        expect(find.byType(RubberCommand), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await frames(tester);
        expect(find.byType(RubberCommand), findsNothing);

        // Barrier tap closes it as well.
        await tester.tap(find.text('Open'));
        await frames(tester);
        await tester.tapAt(const Offset(10, 590));
        await frames(tester);
        expect(find.byType(RubberCommand), findsNothing);
        expect(log, ['emoji']);
      },
    );
  });

  group('RubberCombobox', () {
    const frameworks = [
      RubberComboboxItem(value: 'next', label: 'Next.js'),
      RubberComboboxItem(value: 'svelte', label: 'SvelteKit'),
      RubberComboboxItem(value: 'nuxt', label: 'Nuxt.js'),
      RubberComboboxItem(value: 'remix', label: 'Remix'),
      RubberComboboxItem(value: 'astro', label: 'Astro'),
    ];

    testWidgets('search + Enter picks, focus returns, picking again clears', (
      tester,
    ) async {
      String? value;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberCombobox<String>(
              items: frameworks,
              value: value,
              placeholder: 'Select framework...',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Select framework...'));
      await frames(tester);
      expect(find.text('Remix'), findsOneWidget);
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(
        editable.focusNode.hasFocus,
        isTrue,
        reason: 'the search field is focused',
      );

      await tester.enterText(find.byType(EditableText), 'svel');
      await tester.pump();
      expect(find.text('Remix'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(value, 'svelte');
      expect(find.byType(EditableText), findsNothing, reason: 'closed');
      expect(find.text('SvelteKit'), findsOneWidget);
      final focus = FocusManager.instance.primaryFocus;
      expect(
        focus?.context?.findAncestorWidgetOfExactType<RubberCombobox<String>>(),
        isNotNull,
        reason: 'focus is back on the trigger',
      );

      // Reopen with the keyboard: the picked item has a check; pick it again to clear.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(
        find.byWidgetPredicate(
          (w) => w is RubberIcon && w.icon == RubberIcons.check,
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('SvelteKit').last);
      await frames(tester);
      expect(value, isNull);
      expect(find.text('Select framework...'), findsOneWidget);
    });

    testWidgets('multiple mode toggles values, stays open and removes chips', (
      tester,
    ) async {
      var values = <String>['next'];
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberCombobox<String>.multiple(
              items: frameworks,
              values: values,
              width: 320,
              onValuesChanged: (v) => setState(() => values = v),
            ),
          ),
        ),
      );
      expect(find.text('Next.js'), findsOneWidget, reason: 'chip');
      await tester.tap(find.byType(RubberCombobox<String>));
      await frames(tester);
      await tester.tap(find.text('Remix'));
      await frames(tester);
      expect(values, ['next', 'remix']);
      expect(find.byType(EditableText), findsOneWidget, reason: 'still open');
      expect(
        find.byWidgetPredicate(
          (w) => w is RubberIcon && w.icon == RubberIcons.check,
        ),
        findsNWidgets(2),
      );
      await tester.tap(find.text('Next.js').last);
      await frames(tester);
      expect(values, ['remix']);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.byType(EditableText), findsNothing);
      // The chip's x removes the value without opening the panel.
      await tester.tap(find.bySemanticsLabel('Remove Remix'));
      await frames(tester);
      expect(values, isEmpty);
      expect(find.byType(EditableText), findsNothing);
    });

    testWidgets('disabled combobox does not open', (tester) async {
      await tester.pumpWidget(
        app(
          const RubberCombobox<String>(items: frameworks, placeholder: 'Pick'),
        ),
      );
      await tester.tap(find.text('Pick'));
      await frames(tester);
      expect(find.byType(EditableText), findsNothing);
    });

    testWidgets('side placement works in a panel next to the trigger', (
      tester,
    ) async {
      String? value;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberCombobox<String>(
              items: frameworks,
              value: value,
              width: 140,
              side: RubberSide.right,
              placeholder: '+ Set status',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.text('+ Set status'));
      await frames(tester);
      final trigger = tester.getRect(find.byType(RubberCombobox<String>));
      expect(
        tester.getRect(find.byType(RubberPanel)).left,
        greaterThanOrEqualTo(trigger.right),
      );
      await tester.tap(find.text('Astro'));
      await frames(tester);
      expect(value, 'astro');
    });
  });
}
