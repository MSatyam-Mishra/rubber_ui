import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slime_ui/src/components/button.dart';
import 'package:slime_ui/src/components/dialog.dart';
import 'package:slime_ui/src/components/drawer.dart';
import 'package:slime_ui/src/components/sheet.dart';
import 'package:slime_ui/src/components/sidebar.dart';
import 'package:slime_ui/src/components/sonner.dart';
import 'package:slime_ui/src/components/toast.dart';
import 'package:slime_ui/src/foundation/slime_app.dart';
import 'package:slime_ui/src/foundation/slime_body.dart';
import 'package:slime_ui/src/foundation/slime_color.dart';
import 'package:slime_ui/src/foundation/slime_icons.dart';
import 'package:slime_ui/src/foundation/slime_indicator.dart';
import 'package:slime_ui/src/foundation/slime_overlay.dart';
import 'package:slime_ui/src/foundation/slime_theme.dart';

Widget app(Widget child) => SlimeApp(
      theme: SlimeThemeData.light(alive: false),
      home: Align(alignment: Alignment.topLeft, child: Padding(padding: const EdgeInsets.all(40), child: child)),
    );

Future<void> frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A button that calls [onPressed] with a context inside the app.
Widget opener(void Function(BuildContext context) onPressed, {String label = 'Open'}) =>
    Builder(builder: (context) => SlimeButton(onPressed: () => onPressed(context), child: Text(label)));

final Finder closeIcon = find.byWidgetPredicate((w) => w is SlimeIcon && w.icon == SlimeIcons.close);

Future<void> clearToasts(WidgetTester tester) async {
  SlimeSonner.dismiss();
  await frames(tester, 30);
  SlimeSonner.config = const SlimeToasterConfig();
}

void main() {
  group('Dialog', () {
    testWidgets('opens, shows its parts and closes with the x button', (tester) async {
      Object? result = 'unset';
      await tester.pumpWidget(app(opener((c) async {
        result = await showSlimeDialog<String>(
          context: c,
          builder: (_) => const SlimeDialog(
            title: Text('Edit profile'),
            description: Text('Make changes to your profile here.'),
            actions: [SlimeDialogClose(result: 'saved', child: Text('Save changes'))],
            child: Text('Body content'),
          ),
        );
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.text('Make changes to your profile here.'), findsOneWidget);
      expect(find.text('Body content'), findsOneWidget);
      expect(closeIcon, findsOneWidget);

      await tester.tap(closeIcon);
      await frames(tester);
      expect(find.text('Edit profile'), findsNothing);
      expect(result, isNull);
    });

    testWidgets('footer action returns a result', (tester) async {
      Object? result;
      await tester.pumpWidget(app(opener((c) async {
        result = await showSlimeDialog<String>(
          context: c,
          builder: (_) => const SlimeDialog(
            title: Text('Edit profile'),
            actions: [SlimeDialogClose(result: 'saved', child: Text('Save changes'))],
          ),
        );
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      await tester.tap(find.text('Save changes'));
      await frames(tester);
      expect(find.text('Edit profile'), findsNothing);
      expect(result, 'saved');
    });

    testWidgets('closes on barrier tap and Escape, unless the barrier is not dismissible', (tester) async {
      var dismissible = true;
      await tester.pumpWidget(app(opener((c) {
        showSlimeDialog<void>(
          context: c,
          barrierDismissible: dismissible,
          builder: (_) => const SlimeDialog(title: Text('Hello')),
        );
      })));

      await tester.tap(find.text('Open'));
      await frames(tester);
      await tester.tapAt(const Offset(4, 590));
      await frames(tester);
      expect(find.text('Hello'), findsNothing);

      await tester.tap(find.text('Open'));
      await frames(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.text('Hello'), findsNothing);

      dismissible = false;
      await tester.tap(find.text('Open'));
      await frames(tester);
      await tester.tapAt(const Offset(4, 590));
      await frames(tester);
      expect(find.text('Hello'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.text('Hello'), findsNothing);
    });

    testWidgets('long content scrolls inside the dialog', (tester) async {
      await tester.pumpWidget(app(opener((c) {
        showSlimeDialog<void>(
          context: c,
          builder: (_) => SlimeDialog(
            title: const Text('Terms'),
            actions: const [SlimeDialogClose(child: Text('Accept'))],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (var i = 0; i < 60; i++) Text('Clause $i')],
            ),
          ),
        );
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(tester.takeException(), isNull);
      // Header and footer stay on screen.
      expect(tester.getRect(find.text('Terms')).top, greaterThan(0));
      expect(tester.getRect(find.text('Accept')).bottom, lessThan(600));
      expect(tester.getRect(find.text('Clause 59')).top, greaterThan(600));

      await tester.drag(find.text('Clause 5'), const Offset(0, -3000));
      await frames(tester);
      expect(tester.getRect(find.text('Clause 59')).bottom, lessThan(600));
    });
  });

  group('Sheet', () {
    Widget sheetApp({SlimeSide side = SlimeSide.right, ValueChanged<Object?>? onResult}) => app(opener((c) async {
          final r = await showSlimeSheet<String>(
            context: c,
            side: side,
            builder: (_) => const SlimeSheet(
              title: Text('Sheet title'),
              description: Text('Sheet description'),
              actions: [SlimeDialogClose(result: 'saved', child: Text('Save'))],
              child: Text('Sheet body'),
            ),
          );
          onResult?.call(r);
        }));

    testWidgets('slides in from each side and sits against that edge', (tester) async {
      for (final side in SlimeSide.values) {
        await tester.pumpWidget(sheetApp(side: side));
        await tester.tap(find.text('Open'));
        await frames(tester);
        final r = tester.getRect(find.text('Sheet title'));
        switch (side) {
          case SlimeSide.right:
            expect(r.left, greaterThan(800 - 384 - 1));
          case SlimeSide.left:
            expect(r.right, lessThan(384));
            expect(r.left, greaterThan(0));
          case SlimeSide.top:
            expect(r.top, lessThan(60));
          case SlimeSide.bottom:
            expect(r.top, greaterThan(300));
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await frames(tester);
        expect(find.text('Sheet title'), findsNothing, reason: '$side sheet closes on Escape');
      }
    });

    testWidgets('a short drag springs back, a long drag or a flick dismisses', (tester) async {
      Object? result = 'unset';
      await tester.pumpWidget(sheetApp(onResult: (r) => result = r));
      await tester.tap(find.text('Open'));
      await frames(tester);
      final rest = tester.getRect(find.text('Sheet title'));

      await tester.drag(find.text('Sheet body'), const Offset(50, 0));
      await frames(tester);
      expect(find.text('Sheet title'), findsOneWidget);
      expect(tester.getRect(find.text('Sheet title')).left, moreOrLessEquals(rest.left, epsilon: 1));

      // Pulling the other way stretches the rubber, then it springs back.
      final gesture = await tester.startGesture(tester.getCenter(find.text('Sheet body')));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-30, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final pulled = tester.getRect(find.text('Sheet title')).left;
      expect(pulled, lessThan(rest.left - 20));
      expect(pulled, greaterThan(rest.left - 120)); // resistance: far less than 300 px
      await gesture.up();
      await frames(tester);
      expect(tester.getRect(find.text('Sheet title')).left, moreOrLessEquals(rest.left, epsilon: 1));

      await tester.drag(find.text('Sheet body'), const Offset(260, 0));
      await frames(tester);
      expect(find.text('Sheet title'), findsNothing);
      expect(result, isNull);

      await tester.tap(find.text('Open'));
      await frames(tester);
      await tester.fling(find.text('Sheet body'), const Offset(70, 0), 1500);
      await frames(tester);
      expect(find.text('Sheet title'), findsNothing);
    });

    testWidgets('barrier tap closes it and footer actions return a result', (tester) async {
      Object? result = 'unset';
      await tester.pumpWidget(sheetApp(onResult: (r) => result = r));
      await tester.tap(find.text('Open'));
      await frames(tester);
      await tester.tapAt(const Offset(20, 300));
      await frames(tester);
      expect(find.text('Sheet title'), findsNothing);
      expect(result, isNull);

      await tester.tap(find.text('Open'));
      await frames(tester);
      await tester.tap(find.text('Save'));
      await frames(tester);
      expect(find.text('Sheet title'), findsNothing);
      expect(result, 'saved');
    });
  });

  group('Drawer', () {
    Widget drawerApp({List<double>? snapPoints}) => app(opener((c) {
          showSlimeDrawer<void>(
            context: c,
            snapPoints: snapPoints,
            builder: (_) => const SlimeDrawer(
              title: Text('Move Goal'),
              description: Text('Set your daily activity goal.'),
              actions: [SlimeDialogClose(child: Text('Cancel'))],
              child: SizedBox(height: 120, child: Center(child: Text('350'))),
            ),
          );
        }));

    testWidgets('rises from the bottom; pull up springs back, pull down dismisses', (tester) async {
      await tester.pumpWidget(drawerApp());
      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(find.byType(SlimeSheetHandle), findsOneWidget);
      final rest = tester.getRect(find.text('Move Goal'));
      expect(rest.top, greaterThan(250));
      expect(tester.getRect(find.text('Cancel')).bottom, lessThan(600));

      await tester.drag(find.text('350'), const Offset(0, -200));
      await frames(tester);
      expect(tester.getRect(find.text('Move Goal')).top, moreOrLessEquals(rest.top, epsilon: 1));

      await tester.drag(find.text('350'), const Offset(0, 60));
      await frames(tester);
      expect(tester.getRect(find.text('Move Goal')).top, moreOrLessEquals(rest.top, epsilon: 1));

      await tester.fling(find.text('350'), const Offset(0, 60), 1600);
      await frames(tester);
      expect(find.text('Move Goal'), findsNothing);
    });

    testWidgets('rests at snap points', (tester) async {
      await tester.pumpWidget(drawerApp(snapPoints: [0.5, 1.0]));
      await tester.tap(find.text('Open'));
      await frames(tester);
      final half = tester.getRect(find.text('Move Goal')).top;
      expect(half, inInclusiveRange(290, 360));

      await tester.drag(find.text('Move Goal'), const Offset(0, -240));
      await frames(tester);
      final full = tester.getRect(find.text('Move Goal')).top;
      expect(full, lessThan(80));

      await tester.drag(find.text('Move Goal'), const Offset(0, 240));
      await frames(tester);
      expect(tester.getRect(find.text('Move Goal')).top, moreOrLessEquals(half, epsilon: 2));

      await tester.drag(find.text('Move Goal'), const Offset(0, 220));
      await frames(tester);
      expect(find.text('Move Goal'), findsNothing);
    });
  });

  group('Sonner', () {
    testWidgets('shows a toast that dismisses itself', (tester) async {
      var autoClosed = 0;
      await tester.pumpWidget(app(opener((c) {
        SlimeSonner.show(
          c,
          'Event has been created',
          description: 'Sunday, December 03, 2023 at 9:00 AM',
          duration: const Duration(seconds: 2),
          onAutoClose: () => autoClosed++,
        );
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(find.text('Event has been created'), findsOneWidget);
      final r = tester.getRect(find.text('Event has been created'));
      expect(r.left, greaterThan(400));
      expect(r.top, greaterThan(450));
      expect(SlimeSonner.ids, hasLength(1));

      await frames(tester, 40);
      expect(find.text('Event has been created'), findsNothing);
      expect(autoClosed, 1);
      expect(SlimeSonner.ids, isEmpty);
    });

    testWidgets('action runs its callback and dismisses the toast', (tester) async {
      var undone = 0;
      var dismissed = 0;
      await tester.pumpWidget(app(opener((c) {
        SlimeSonner.success(
          c,
          'Saved',
          action: SlimeSonnerAction(label: 'Undo', onPressed: () => undone++),
          onDismissed: () => dismissed++,
        );
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(find.byWidgetPredicate((w) => w is SlimeIcon && w.icon == SlimeIcons.circleCheck), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await frames(tester);
      expect(undone, 1);
      expect(dismissed, 1);
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('promise turns a loading toast into a success toast', (tester) async {
      final completer = Completer<String>();
      await tester.pumpWidget(app(opener((c) {
        SlimeSonner.promise<String>(
          c,
          completer.future,
          loading: 'Loading...',
          success: (name) => '$name has been added',
          error: (_) => 'Error',
        );
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(find.text('Loading...'), findsOneWidget);
      completer.complete('Sonner');
      await frames(tester);
      expect(find.text('Loading...'), findsNothing);
      expect(find.text('Sonner has been added'), findsOneWidget);
      await clearToasts(tester);
      expect(find.text('Sonner has been added'), findsNothing);
    });

    testWidgets('promise errors become error toasts; dismiss(id) removes one', (tester) async {
      final completer = Completer<int>();
      late Object other;
      await tester.pumpWidget(app(opener((c) {
        SlimeSonner.promise<int>(c, completer.future, loading: 'Working', success: (_) => 'Done', error: (e) => 'Failed: $e');
        other = SlimeSonner.info(c, 'Heads up');
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      completer.completeError('boom');
      await frames(tester);
      expect(find.text('Failed: boom'), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is SlimeIcon && w.icon == SlimeIcons.circleAlert), findsOneWidget);
      SlimeSonner.dismiss(other);
      await frames(tester);
      expect(find.text('Heads up'), findsNothing);
      expect(find.text('Failed: boom'), findsOneWidget);
      await clearToasts(tester);
    });

    testWidgets('swiping right dismisses, a short swipe snaps back', (tester) async {
      await tester.pumpWidget(app(opener((c) => SlimeSonner.show(c, 'Swipe me', duration: SlimeSonner.forever))));
      await tester.tap(find.text('Open'));
      await frames(tester);
      final rest = tester.getRect(find.text('Swipe me'));
      await tester.drag(find.text('Swipe me'), const Offset(40, 0));
      await frames(tester);
      expect(tester.getRect(find.text('Swipe me')).left, moreOrLessEquals(rest.left, epsilon: 1));

      await tester.drag(find.text('Swipe me'), const Offset(-60, 0));
      await frames(tester);
      expect(tester.getRect(find.text('Swipe me')).left, moreOrLessEquals(rest.left, epsilon: 1));

      await tester.drag(find.text('Swipe me'), const Offset(220, 0));
      await frames(tester);
      expect(find.text('Swipe me'), findsNothing);
      expect(SlimeSonner.ids, isEmpty);
    });

    testWidgets('hovering pauses the timer and fans the pile out', (tester) async {
      await tester.pumpWidget(app(opener((c) {
        for (final name in ['First', 'Second', 'Third']) {
          SlimeSonner.show(c, name, duration: const Duration(seconds: 2));
        }
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      final collapsedFirst = tester.getRect(find.text('First'));
      final third = tester.getRect(find.text('Third'));
      expect(third.top - collapsedFirst.top, lessThan(40)); // piled up

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(find.text('Third')));
      await frames(tester);
      final fannedFirst = tester.getRect(find.text('First'));
      expect(third.top - fannedFirst.top, greaterThan(80)); // fanned out

      await frames(tester, 60); // 3 s: paused while hovered
      expect(find.text('Third'), findsOneWidget);
      expect(SlimeSonner.ids, hasLength(3));

      await mouse.moveTo(const Offset(5, 5));
      await frames(tester, 60);
      expect(SlimeSonner.ids, isEmpty);
      expect(find.text('Third'), findsNothing);
      await mouse.removePointer();
    });

    testWidgets('toasts use the theme of the context that showed them', (tester) async {
      await tester.pumpWidget(SlimeApp(
        theme: SlimeThemeData.light(alive: false),
        home: SlimeTheme(
          data: SlimeThemeData.dark(alive: false),
          child: Center(child: opener((c) => SlimeSonner.show(c, 'Dark toast'))),
        ),
      ));
      await tester.tap(find.text('Open'));
      await frames(tester);
      final body = tester.widget<SlimeBody>(
        find.ancestor(of: find.text('Dark toast'), matching: find.byType(SlimeBody)).first,
      );
      expect(body.color, SlimeColor.nebula);
      await clearToasts(tester);
    });

    testWidgets('custom toasts, positions and the visible limit', (tester) async {
      SlimeSonner.config = const SlimeToasterConfig(position: SlimeSonnerPosition.topCenter, visibleToasts: 2);
      await tester.pumpWidget(app(opener((c) {
        for (var i = 0; i < 4; i++) {
          SlimeSonner.custom(c, builder: (context, dismiss) => Text('Custom $i'), padding: const EdgeInsets.all(16));
        }
      })));
      await tester.tap(find.text('Open'));
      await frames(tester);
      final r = tester.getRect(find.text('Custom 3'));
      expect(r.top, lessThan(100));
      expect((r.center.dx - 400).abs(), lessThan(200));
      expect(SlimeSonner.ids, hasLength(4));
      // Only the two newest are visible.
      double opacityOf(String text) => tester
          .widget<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)).last)
          .opacity;
      expect(opacityOf('Custom 3'), greaterThan(0.9));
      expect(opacityOf('Custom 0'), lessThan(0.05));
      await clearToasts(tester);
    });
  });

  group('Toast', () {
    testWidgets('shows one legacy toast at a time and runs its action', (tester) async {
      var retried = 0;
      await tester.pumpWidget(app(Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          opener((c) => SlimeToast.show(c, title: 'Scheduled: Catch up', description: 'Friday at 5:57 PM'), label: 'One'),
          opener(
            (c) => SlimeToast.show(
              c,
              title: 'Uh oh! Something went wrong.',
              description: 'There was a problem with your request.',
              variant: SlimeToastVariant.destructive,
              action: SlimeToastAction(label: 'Try again', onPressed: () => retried++),
            ),
            label: 'Two',
          ),
        ],
      )));
      await tester.tap(find.text('One'));
      await frames(tester);
      expect(find.text('Scheduled: Catch up'), findsOneWidget);

      await tester.tap(find.text('Two'));
      await frames(tester);
      expect(find.text('Scheduled: Catch up'), findsNothing);
      expect(find.text('Uh oh! Something went wrong.'), findsOneWidget);
      final body = tester.widget<SlimeBody>(
        find.ancestor(of: find.text('Uh oh! Something went wrong.'), matching: find.byType(SlimeBody)).first,
      );
      expect(body.color, SlimeColor.cherry);

      await tester.tap(find.text('Try again'));
      await frames(tester);
      expect(retried, 1);
      expect(find.text('Uh oh! Something went wrong.'), findsNothing);
    });

    testWidgets('dismisses after its duration and via its close button', (tester) async {
      await tester.pumpWidget(app(Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          opener(
            (c) => SlimeToast.show(c, description: 'Your message has been sent.', duration: const Duration(seconds: 1)),
            label: 'Short',
          ),
          opener((c) => SlimeToast.show(c, description: 'Stays a while.', duration: const Duration(seconds: 30)), label: 'Long'),
        ],
      )));
      await tester.tap(find.text('Short'));
      await frames(tester, 10);
      expect(find.text('Your message has been sent.'), findsOneWidget);
      await frames(tester, 30);
      expect(find.text('Your message has been sent.'), findsNothing);

      await tester.tap(find.text('Long'));
      await frames(tester);
      expect(find.text('Stays a while.'), findsOneWidget);
      await tester.tap(closeIcon);
      await frames(tester);
      expect(find.text('Stays a while.'), findsNothing);
      expect(SlimeSonner.ids, isEmpty);
    });
  });

  group('Sidebar', () {
    Widget sidebarApp({
      double width = 720,
      String active = 'Models',
      ValueChanged<String>? onSelect,
      bool? collapsed,
    }) {
      SlimeSidebarItem item(String label, {List<Widget> items = const [], bool enabled = true}) => SlimeSidebarItem(
            label: label,
            icon: const SlimeIcon(SlimeIcons.layers),
            active: active == label,
            enabled: enabled,
            onPressed: () => onSelect?.call(label),
            items: items,
          );
      return app(SizedBox(
        width: width,
        height: 500,
        child: SlimeSidebarLayout(
          collapsed: collapsed,
          sidebar: SlimeSidebar(
            header: const SlimeSidebarItem(label: 'Acme Inc', subtitle: 'Enterprise', size: SlimeSidebarItemSize.lg),
            footer: const SlimeSidebarItem(label: 'shadcn', subtitle: 'm@example.com', size: SlimeSidebarItemSize.lg),
            children: [
              SlimeSidebarGroup(
                label: 'Platform',
                children: [
                  item('Playground', items: [
                    SlimeSidebarItem(label: 'History', active: active == 'History', onPressed: () => onSelect?.call('History')),
                    SlimeSidebarItem(label: 'Starred', active: active == 'Starred'),
                  ]),
                  item('Models'),
                  item('Disabled', enabled: false),
                ],
              ),
              const SlimeSidebarGroup(
                label: 'Projects',
                collapsible: true,
                children: [SlimeSidebarItem(label: 'Design Engineering')],
              ),
            ],
          ),
          child: const Align(alignment: Alignment.topLeft, child: SlimeSidebarTrigger()),
        ),
      ));
    }

    double sidebarWidth(WidgetTester tester) => tester.getSize(find.byType(SlimeSidebar)).width;

    testWidgets('items fire, disabled items do not, the blob follows the active item', (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(sidebarApp(onSelect: selected.add));
      await frames(tester);
      expect(find.text('Platform'), findsOneWidget);
      expect(find.text('Acme Inc'), findsOneWidget);
      expect(tester.widget<SlimeIndicator>(find.byType(SlimeIndicator)).active, isNotNull);

      await tester.tap(find.text('Models'));
      await tester.tap(find.text('Disabled'));
      await frames(tester);
      expect(selected, ['Models']);

      // Sub-items spring open.
      expect(find.text('History'), findsNothing);
      await tester.tap(find.text('Playground'));
      await frames(tester);
      expect(selected, ['Models', 'Playground']);
      await tester.tap(find.text('History'));
      await frames(tester);
      expect(selected.last, 'History');

      // Collapsible group closes.
      await tester.tap(find.text('Projects'));
      await frames(tester);
      expect(find.text('Design Engineering'), findsNothing);
      await tester.tap(find.text('Projects'));
      await frames(tester);
      expect(find.text('Design Engineering'), findsOneWidget);
    });

    testWidgets('an active sub-item opens its parent and owns the blob', (tester) async {
      await tester.pumpWidget(sidebarApp(active: 'History'));
      await frames(tester);
      expect(find.text('History'), findsOneWidget);
      final indicator = tester.widget<SlimeIndicator>(find.byType(SlimeIndicator));
      final owner = indicator.active;
      expect(owner, isA<State>());
      expect((owner! as State).widget, isA<SlimeSidebarItem>().having((w) => w.label, 'label', 'History'));
    });

    testWidgets('the trigger and Ctrl+B collapse it to an icon rail', (tester) async {
      await tester.pumpWidget(sidebarApp());
      await frames(tester);
      expect(sidebarWidth(tester), moreOrLessEquals(256, epsilon: 1));

      await tester.tap(find.byType(SlimeSidebarTrigger));
      await frames(tester);
      expect(sidebarWidth(tester), moreOrLessEquals(64, epsilon: 1));
      expect(tester.takeException(), isNull);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await frames(tester);
      expect(sidebarWidth(tester), moreOrLessEquals(256, epsilon: 1));
    });

    testWidgets('controlled collapsed state reports changes', (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(app(SizedBox(
        width: 700,
        height: 400,
        child: StatefulBuilder(
          builder: (context, setState) => SlimeSidebarLayout(
            collapsed: changes.isNotEmpty && changes.last,
            onCollapsedChanged: (v) => setState(() => changes.add(v)),
            sidebar: const SlimeSidebar(children: [SlimeSidebarItem(label: 'Home')]),
            child: const SlimeSidebarTrigger(),
          ),
        ),
      )));
      await tester.tap(find.byType(SlimeSidebarTrigger));
      await frames(tester);
      expect(changes, [true]);
      expect(sidebarWidth(tester), moreOrLessEquals(64, epsilon: 1));
    });

    testWidgets('narrow layouts open the sidebar as an overlay', (tester) async {
      await tester.pumpWidget(sidebarApp(width: 420));
      await frames(tester);
      expect(find.byType(SlimeSidebar), findsNothing);
      await tester.tap(find.byType(SlimeSidebarTrigger));
      await frames(tester);
      expect(find.byType(SlimeSidebar), findsOneWidget);
      expect(find.text('Models'), findsOneWidget);
      await tester.tapAt(const Offset(440, 300));
      await frames(tester);
      expect(find.byType(SlimeSidebar), findsNothing);
    });
  });
}
