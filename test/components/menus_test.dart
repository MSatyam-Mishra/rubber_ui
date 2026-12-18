import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/src/components/button.dart';
import 'package:rubber_ui/src/components/context_menu.dart';
import 'package:rubber_ui/src/components/dropdown_menu.dart';
import 'package:rubber_ui/src/components/menu.dart';
import 'package:rubber_ui/src/components/menubar.dart';
import 'package:rubber_ui/src/components/navigation_menu.dart';
import 'package:rubber_ui/src/foundation/rubber_app.dart';
import 'package:rubber_ui/src/foundation/rubber_body.dart';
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

Future<TestGesture> mouse(WidgetTester tester) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: const Offset(780, 580));
  addTearDown(gesture.removePointer);
  return gesture;
}

/// The single highlight blob of the open menu sits on the entry [label].
void expectBlobOn(WidgetTester tester, String label) {
  final blob = find.descendant(
    of: find.byType(RubberIndicator),
    matching: find.byType(RubberBody),
  );
  expect(blob, findsOneWidget);
  final target = find.ancestor(
    of: find.text(label),
    matching: find.byType(RubberIndicatorTarget),
  );
  final a = tester.getRect(blob), b = tester.getRect(target);
  expect(
    (a.topLeft - b.topLeft).distance,
    lessThan(1.0),
    reason: 'blob $a vs $label $b',
  );
  expect(
    (a.bottomRight - b.bottomRight).distance,
    lessThan(1.0),
    reason: 'blob $a vs $label $b',
  );
}

void main() {
  testWidgets(
    'dropdown opens on tap, ignores disabled items, selects and closes',
    (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(
        app(
          RubberDropdownMenu(
            builder: (context, controller) => RubberButton(
              onPressed: controller.toggle,
              child: const Text('Open'),
            ),
            children: [
              const RubberMenuLabel(child: Text('My Account')),
              RubberMenuItem(
                shortcut: '⇧⌘P',
                onSelected: () => selected.add('profile'),
                child: const Text('Profile'),
              ),
              RubberMenuItem(
                enabled: false,
                onSelected: () => selected.add('api'),
                child: const Text('API'),
              ),
              const RubberMenuSeparator(),
              RubberMenuItem(
                destructive: true,
                onSelected: () => selected.add('logout'),
                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      );
      expect(find.text('Profile'), findsNothing);

      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(find.text('My Account'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('⇧⌘P'), findsOneWidget);

      await tester.tap(find.text('API'));
      await frames(tester);
      expect(selected, isEmpty);
      expect(
        find.text('Profile'),
        findsOneWidget,
        reason: 'disabled items do not close the menu',
      );

      await tester.tap(find.text('Log out'));
      await frames(tester);
      expect(selected, ['logout']);
      expect(find.text('Profile'), findsNothing);
    },
  );

  testWidgets(
    'dropdown keyboard: Enter opens with the first item lit, arrows skip disabled, focus returns',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final selected = <String>[];
      await tester.pumpWidget(
        app(
          RubberDropdownMenu(
            builder: (context, controller) => RubberButton(
              focusNode: focus,
              autofocus: true,
              onPressed: controller.toggle,
              child: const Text('Open'),
            ),
            children: [
              RubberMenuItem(
                onSelected: () => selected.add('alpha'),
                child: const Text('Alpha'),
              ),
              RubberMenuItem(
                enabled: false,
                onSelected: () => selected.add('beta'),
                child: const Text('Beta'),
              ),
              RubberMenuItem(
                onSelected: () => selected.add('charlie'),
                child: const Text('Charlie'),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(find.text('Alpha'), findsOneWidget);
      expect(
        focus.hasPrimaryFocus,
        isFalse,
        reason: 'focus moves into the menu',
      );
      expectBlobOn(tester, 'Alpha');

      await tester.sendKeyEvent(
        LogicalKeyboardKey.arrowDown,
      ); // Alpha -> Charlie (Beta is disabled)
      await frames(tester);
      expectBlobOn(tester, 'Charlie');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(selected, ['charlie']);
      expect(find.text('Alpha'), findsNothing);
      expect(
        focus.hasPrimaryFocus,
        isTrue,
        reason: 'focus returns to the trigger',
      );

      // ArrowDown on the trigger opens too; ArrowUp wraps to the last item.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await frames(tester);
      expect(find.text('Alpha'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await frames(tester);
      expect(selected, ['charlie', 'charlie']);

      // Escape closes without selecting.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(find.text('Alpha'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.text('Alpha'), findsNothing);
      expect(selected, hasLength(2));
      expect(focus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets('type-ahead jumps to the matching item', (tester) async {
    String? selected;
    await tester.pumpWidget(
      app(
        RubberDropdownMenu(
          builder: (context, controller) => RubberButton(
            autofocus: true,
            onPressed: controller.toggle,
            child: const Text('Open'),
          ),
          children: [
            for (final name in ['Apple', 'Banana', 'Cherry', 'Blueberry'])
              RubberMenuItem(
                onSelected: () => selected = name,
                child: Text(name),
              ),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await frames(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await frames(tester);
    expect(selected, 'Cherry');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await frames(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await frames(tester);
    expect(selected, 'Blueberry');
  });

  testWidgets('checkbox and radio items toggle and keep the menu open', (
    tester,
  ) async {
    bool status = true;
    bool panel = false;
    String position = 'bottom';
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) => RubberDropdownMenu(
            builder: (context, controller) => RubberButton(
              onPressed: controller.toggle,
              child: const Text('Open'),
            ),
            children: [
              RubberMenuCheckboxItem(
                value: status,
                onChanged: (v) => setState(() => status = v),
                child: const Text('Status Bar'),
              ),
              RubberMenuCheckboxItem(
                value: false,
                onChanged: null,
                child: const Text('Activity Bar'),
              ),
              RubberMenuCheckboxItem(
                value: panel,
                onChanged: (v) => setState(() => panel = v),
                child: const Text('Panel'),
              ),
              const RubberMenuSeparator(),
              RubberMenuRadioGroup<String>(
                value: position,
                onChanged: (v) => setState(() => position = v),
                children: const [
                  RubberMenuRadioItem(value: 'top', child: Text('Top')),
                  RubberMenuRadioItem(value: 'bottom', child: Text('Bottom')),
                  RubberMenuRadioItem(
                    value: 'right',
                    enabled: false,
                    child: Text('Right'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await frames(tester);

    await tester.tap(find.text('Status Bar'));
    await frames(tester, 4);
    expect(status, isFalse);
    await tester.tap(find.text('Activity Bar'));
    await tester.tap(find.text('Panel'));
    await frames(tester, 4);
    expect(panel, isTrue);
    await tester.tap(find.text('Top'));
    await frames(tester, 4);
    expect(position, 'top');
    await tester.tap(find.text('Right'));
    await frames(tester, 4);
    expect(position, 'top');
    expect(
      find.text('Status Bar'),
      findsOneWidget,
      reason: 'stays open while toggling',
    );

    final checkbox = tester.getSemantics(find.text('Panel'));
    expect(checkbox.flagsCollection.isChecked, isNotNull);
  });

  testWidgets(
    'submenu opens on hover and with ArrowRight, closes with ArrowLeft, selection closes the tree',
    (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(
        app(
          RubberDropdownMenu(
            builder: (context, controller) => RubberButton(
              autofocus: true,
              onPressed: controller.toggle,
              child: const Text('Open'),
            ),
            children: [
              RubberMenuItem(
                onSelected: () => selected.add('team'),
                child: const Text('Team'),
              ),
              RubberSubmenu(
                label: const Text('Invite users'),
                children: [
                  RubberMenuItem(
                    onSelected: () => selected.add('email'),
                    child: const Text('Email'),
                  ),
                  RubberMenuItem(
                    onSelected: () => selected.add('message'),
                    child: const Text('Message'),
                  ),
                ],
              ),
              RubberMenuItem(
                onSelected: () => selected.add('new'),
                child: const Text('New Team'),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      final pointer = await mouse(tester);

      await tester.tap(find.text('Open'));
      await frames(tester);
      await pointer.moveTo(tester.getCenter(find.text('Invite users')));
      await tester.pump(const Duration(milliseconds: 200));
      await frames(tester);
      expect(find.text('Email'), findsOneWidget);

      // Travel into the submenu and pick an entry: the whole tree closes.
      await pointer.moveTo(tester.getCenter(find.text('Email')));
      await tester.pump();
      await tester.tap(find.text('Email'));
      await frames(tester);
      expect(selected, ['email']);
      expect(find.text('Team'), findsNothing);
      expect(find.text('Email'), findsNothing);

      // Keyboard.
      await pointer.moveTo(const Offset(780, 580));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(find.text('Team'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown); // Invite users
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await frames(tester);
      expect(find.text('Email'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await frames(tester);
      expect(find.text('Email'), findsNothing);
      expect(find.text('Team'), findsOneWidget);
      await tester.sendKeyEvent(
        LogicalKeyboardKey.enter,
      ); // reopens the submenu
      await frames(tester);
      await tester.sendKeyEvent(
        LogicalKeyboardKey.arrowDown,
      ); // Email -> Message
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(selected, ['email', 'message']);
      expect(find.text('Team'), findsNothing);
    },
  );

  testWidgets(
    'context menu opens at the pointer on right-click and long-press',
    (tester) async {
      final selected = <String>[];
      Offset? openedAt;
      var enabled = true;
      late StateSetter update;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return RubberContextMenu(
                enabled: enabled,
                onOpen: (p) => openedAt = p,
                children: [
                  RubberMenuItem(
                    shortcut: '⌘[',
                    onSelected: () => selected.add('back'),
                    child: const Text('Back'),
                  ),
                  RubberMenuItem(enabled: false, child: const Text('Forward')),
                  RubberMenuItem(
                    shortcut: '⌘R',
                    onSelected: () => selected.add('reload'),
                    child: const Text('Reload'),
                  ),
                ],
                child: const SizedBox(
                  width: 300,
                  height: 150,
                  child: Center(child: Text('Right click here')),
                ),
              );
            },
          ),
        ),
      );
      final area = tester.getTopLeft(find.byType(RubberContextMenu));
      final click = area + const Offset(60, 40);

      await tester.tapAt(
        click,
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      await frames(tester);
      expect(find.text('Back'), findsOneWidget);
      expect(openedAt, const Offset(60, 40));
      final back = tester.getTopLeft(find.text('Back'));
      expect(back.dx, greaterThan(click.dx));
      expect(back.dy, greaterThan(click.dy));
      expect(
        (back - click).distance,
        lessThan(60),
        reason: 'the menu opens right at the pointer',
      );

      await tester.tap(find.text('Reload'));
      await frames(tester);
      expect(selected, ['reload']);
      expect(find.text('Back'), findsNothing);

      await tester.longPressAt(area + const Offset(200, 100));
      await frames(tester);
      expect(find.text('Back'), findsOneWidget);
      // A primary click in the area closes it.
      await tester.tapAt(area + const Offset(20, 20));
      await frames(tester);
      expect(find.text('Back'), findsNothing);

      update(() => enabled = false);
      await tester.pump();
      await tester.tapAt(
        click,
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      await frames(tester);
      expect(find.text('Back'), findsNothing);
    },
  );

  testWidgets(
    'menubar: click opens, hover switches, arrows move between menus, Escape returns focus',
    (tester) async {
      final selected = <String>[];
      var bookmarks = true;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberMenubar(
              children: [
                RubberMenubarMenu(
                  label: const Text('File'),
                  children: [
                    RubberMenuItem(
                      shortcut: '⌘T',
                      onSelected: () => selected.add('tab'),
                      child: const Text('New Tab'),
                    ),
                  ],
                ),
                RubberMenubarMenu(
                  label: const Text('Edit'),
                  children: [
                    RubberMenuItem(
                      onSelected: () => selected.add('undo'),
                      child: const Text('Undo'),
                    ),
                  ],
                ),
                RubberMenubarMenu(
                  label: const Text('View'),
                  children: [
                    RubberMenuCheckboxItem(
                      value: bookmarks,
                      onChanged: (v) => setState(() => bookmarks = v),
                      child: const Text('Bookmarks Bar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      final pointer = await mouse(tester);

      await tester.tap(find.text('File'));
      await frames(tester);
      expect(find.text('New Tab'), findsOneWidget);

      await pointer.moveTo(tester.getCenter(find.text('Edit')));
      await frames(tester);
      expect(find.text('Undo'), findsOneWidget);
      expect(
        find.text('New Tab'),
        findsNothing,
        reason: 'hovering another trigger switches menus',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await frames(tester);
      expect(find.text('Bookmarks Bar'), findsOneWidget);
      expect(find.text('Undo'), findsNothing);

      await tester.sendKeyEvent(
        LogicalKeyboardKey.enter,
      ); // first item is lit: toggles the checkbox
      await frames(tester, 4);
      expect(bookmarks, isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.text('Bookmarks Bar'), findsNothing);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'RubberMenubar trigger 2',
      );

      // On a focused trigger: ArrowLeft moves, Enter opens.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'RubberMenubar trigger 1',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(find.text('Undo'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(selected, ['undo']);
      expect(find.text('Undo'), findsNothing);
    },
  );

  testWidgets(
    'navigation menu: hover opens, the panel stays open between triggers, links fire',
    (tester) async {
      var intro = 0, docs = 0;
      await tester.pumpWidget(
        app(
          RubberNavigationMenu(
            children: [
              RubberNavigationMenuItem(
                label: const Text('Getting started'),
                content: SizedBox(
                  width: 300,
                  child: RubberNavigationMenuLink(
                    onPressed: () => intro++,
                    description: const Text('Re-usable rubber components.'),
                    child: const Text('Introduction'),
                  ),
                ),
              ),
              RubberNavigationMenuItem(
                label: const Text('Components'),
                content: SizedBox(
                  width: 420,
                  child: RubberNavigationMenuLink(
                    onPressed: () {},
                    child: const Text('Alert Dialog'),
                  ),
                ),
              ),
              RubberNavigationMenuLink(
                onPressed: () => docs++,
                child: const Text('Docs'),
              ),
            ],
          ),
        ),
      );
      final pointer = await mouse(tester);

      await pointer.moveTo(tester.getCenter(find.text('Getting started')));
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        find.text('Introduction'),
        findsNothing,
        reason: 'opens after a short hover delay',
      );
      await tester.pump(const Duration(milliseconds: 150));
      await frames(tester);
      expect(find.text('Introduction'), findsOneWidget);
      expect(find.text('Re-usable rubber components.'), findsOneWidget);

      // Moving to the next trigger swaps the content without closing the panel.
      await pointer.moveTo(tester.getCenter(find.text('Components')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('Alert Dialog'), findsOneWidget);
      await frames(tester);
      expect(find.text('Introduction'), findsNothing);
      expect(find.text('Alert Dialog'), findsOneWidget);

      // Leaving closes it after a moment.
      await pointer.moveTo(const Offset(780, 580));
      await tester.pump(const Duration(milliseconds: 300));
      await frames(tester);
      expect(find.text('Alert Dialog'), findsNothing);

      // Click toggles; links fire and close.
      await tester.tap(find.text('Getting started'));
      await frames(tester);
      expect(find.text('Introduction'), findsOneWidget);
      await tester.tap(find.text('Introduction'));
      await frames(tester);
      expect(intro, 1);
      expect(find.text('Introduction'), findsNothing);
      await tester.tap(find.text('Docs'));
      await frames(tester);
      expect(docs, 1);

      // Keyboard: Tab to the first trigger, ArrowDown jumps into the content, Escape closes.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'RubberNavigationMenu trigger 0',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(find.text('Introduction'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.text('Introduction'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await frames(tester);
      expect(find.text('Introduction'), findsOneWidget);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        isNot('RubberNavigationMenu trigger 0'),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(intro, 2);
      expect(find.text('Introduction'), findsNothing);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'RubberNavigationMenu trigger 0',
      );
    },
  );

  testWidgets('a static RubberMenuList renders entries and keycap shortcuts', (
    tester,
  ) async {
    var hits = 0;
    await tester.pumpWidget(
      app(
        RubberMenuList(
          shortcutStyle: RubberMenuShortcutStyle.keycaps,
          children: [
            RubberMenuItem(
              shortcut: 'Ctrl+K',
              onSelected: () => hits++,
              child: const Text('Search'),
            ),
            RubberMenuItem(
              shortcut: '⇧⌘P',
              onSelected: () => hits++,
              child: const Text('Profile'),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Ctrl'), findsOneWidget);
    expect(find.text('K'), findsOneWidget);
    expect(find.text('⇧'), findsOneWidget);
    expect(find.text('P'), findsOneWidget);
    await tester.tap(find.text('Search'));
    await frames(tester, 4);
    expect(hits, 1);
  });
}
