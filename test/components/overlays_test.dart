import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/src/components/button.dart';
import 'package:rubber_ui/src/components/dialog.dart';
import 'package:rubber_ui/src/components/drawer.dart';
import 'package:rubber_ui/src/components/sheet.dart';
import 'package:rubber_ui/src/components/sidebar.dart';
import 'package:rubber_ui/src/components/sonner.dart';
import 'package:rubber_ui/src/components/toast.dart';
import 'package:rubber_ui/src/foundation/rubber_app.dart';
import 'package:rubber_ui/src/foundation/rubber_body.dart';
import 'package:rubber_ui/src/foundation/rubber_color.dart';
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

/// A button that calls [onPressed] with a context inside the app.
Widget opener(
  void Function(BuildContext context) onPressed, {
  String label = 'Open',
}) => Builder(
  builder: (context) =>
      RubberButton(onPressed: () => onPressed(context), child: Text(label)),
);

final Finder closeIcon = find.byWidgetPredicate(
  (w) => w is RubberIcon && w.icon == RubberIcons.close,
);

Future<void> clearToasts(WidgetTester tester) async {
  RubberSonner.dismiss();
  await frames(tester, 30);
  RubberSonner.config = const RubberToasterConfig();
}

void main() {
  group('Dialog', () {
    testWidgets('opens, shows its parts and closes with the x button', (
      tester,
    ) async {
      Object? result = 'unset';
      await tester.pumpWidget(
        app(
          opener((c) async {
            result = await showRubberDialog<String>(
              context: c,
              builder: (_) => const RubberDialog(
                title: Text('Edit profile'),
                description: Text('Make changes to your profile here.'),
                actions: [
                  RubberDialogClose(
                    result: 'saved',
                    child: Text('Save changes'),
                  ),
                ],
                child: Text('Body content'),
              ),
            );
          }),
        ),
      );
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
      await tester.pumpWidget(
        app(
          opener((c) async {
            result = await showRubberDialog<String>(
              context: c,
              builder: (_) => const RubberDialog(
                title: Text('Edit profile'),
                actions: [
                  RubberDialogClose(
                    result: 'saved',
                    child: Text('Save changes'),
                  ),
                ],
              ),
            );
          }),
        ),
      );
      await tester.tap(find.text('Open'));
      await frames(tester);
      await tester.tap(find.text('Save changes'));
      await frames(tester);
      expect(find.text('Edit profile'), findsNothing);
      expect(result, 'saved');
    });

    testWidgets(
      'closes on barrier tap and Escape, unless the barrier is not dismissible',
      (tester) async {
        var dismissible = true;
        await tester.pumpWidget(
          app(
            opener((c) {
              showRubberDialog<void>(
                context: c,
                barrierDismissible: dismissible,
                builder: (_) => const RubberDialog(title: Text('Hello')),
              );
            }),
          ),
        );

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
      },
    );

    testWidgets('long content scrolls inside the dialog', (tester) async {
      await tester.pumpWidget(
        app(
          opener((c) {
            showRubberDialog<void>(
              context: c,
              builder: (_) => RubberDialog(
                title: const Text('Terms'),
                actions: const [RubberDialogClose(child: Text('Accept'))],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (var i = 0; i < 60; i++) Text('Clause $i')],
                ),
              ),
            );
          }),
        ),
      );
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
    Widget sheetApp({
      RubberSide side = RubberSide.right,
      ValueChanged<Object?>? onResult,
    }) => app(
      opener((c) async {
        final r = await showRubberSheet<String>(
          context: c,
          side: side,
          builder: (_) => const RubberSheet(
            title: Text('Sheet title'),
            description: Text('Sheet description'),
            actions: [RubberDialogClose(result: 'saved', child: Text('Save'))],
            child: Text('Sheet body'),
          ),
        );
        onResult?.call(r);
      }),
    );

    testWidgets('slides in from each side and sits against that edge', (
      tester,
    ) async {
      for (final side in RubberSide.values) {
        await tester.pumpWidget(sheetApp(side: side));
        await tester.tap(find.text('Open'));
        await frames(tester);
        final r = tester.getRect(find.text('Sheet title'));
        switch (side) {
          case RubberSide.right:
            expect(r.left, greaterThan(800 - 384 - 1));
          case RubberSide.left:
            expect(r.right, lessThan(384));
            expect(r.left, greaterThan(0));
          case RubberSide.top:
            expect(r.top, lessThan(60));
          case RubberSide.bottom:
            expect(r.top, greaterThan(300));
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await frames(tester);
        expect(
          find.text('Sheet title'),
          findsNothing,
          reason: '$side sheet closes on Escape',
        );
      }
    });

    testWidgets('a short drag springs back, a long drag or a flick dismisses', (
      tester,
    ) async {
      Object? result = 'unset';
      await tester.pumpWidget(sheetApp(onResult: (r) => result = r));
      await tester.tap(find.text('Open'));
      await frames(tester);
      final rest = tester.getRect(find.text('Sheet title'));

      await tester.drag(find.text('Sheet body'), const Offset(50, 0));
      await frames(tester);
      expect(find.text('Sheet title'), findsOneWidget);
      expect(
        tester.getRect(find.text('Sheet title')).left,
        moreOrLessEquals(rest.left, epsilon: 1),
      );

      // Pulling the other way stretches the rubber, then it springs back.
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Sheet body')),
      );
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-30, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final pulled = tester.getRect(find.text('Sheet title')).left;
      expect(pulled, lessThan(rest.left - 20));
      expect(
        pulled,
        greaterThan(rest.left - 120),
      ); // resistance: far less than 300 px
      await gesture.up();
      await frames(tester);
      expect(
        tester.getRect(find.text('Sheet title')).left,
        moreOrLessEquals(rest.left, epsilon: 1),
      );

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

    testWidgets('barrier tap closes it and footer actions return a result', (
      tester,
    ) async {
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
    Widget drawerApp({List<double>? snapPoints}) => app(
      opener((c) {
        showRubberDrawer<void>(
          context: c,
          snapPoints: snapPoints,
          builder: (_) => const RubberDrawer(
            title: Text('Move Goal'),
            description: Text('Set your daily activity goal.'),
            actions: [RubberDialogClose(child: Text('Cancel'))],
            child: SizedBox(height: 120, child: Center(child: Text('350'))),
          ),
        );
      }),
    );

    testWidgets(
      'rises from the bottom; pull up springs back, pull down dismisses',
      (tester) async {
        await tester.pumpWidget(drawerApp());
        await tester.tap(find.text('Open'));
        await frames(tester);
        expect(find.byType(RubberSheetHandle), findsOneWidget);
        final rest = tester.getRect(find.text('Move Goal'));
        expect(rest.top, greaterThan(250));
        expect(tester.getRect(find.text('Cancel')).bottom, lessThan(600));

        await tester.drag(find.text('350'), const Offset(0, -200));
        await frames(tester);
        expect(
          tester.getRect(find.text('Move Goal')).top,
          moreOrLessEquals(rest.top, epsilon: 1),
        );

        await tester.drag(find.text('350'), const Offset(0, 60));
        await frames(tester);
        expect(
          tester.getRect(find.text('Move Goal')).top,
          moreOrLessEquals(rest.top, epsilon: 1),
        );

        await tester.fling(find.text('350'), const Offset(0, 60), 1600);
        await frames(tester);
        expect(find.text('Move Goal'), findsNothing);
      },
    );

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
      expect(
        tester.getRect(find.text('Move Goal')).top,
        moreOrLessEquals(half, epsilon: 2),
      );

      await tester.drag(find.text('Move Goal'), const Offset(0, 220));
      await frames(tester);
      expect(find.text('Move Goal'), findsNothing);
    });
  });

  group('Sonner', () {
    testWidgets('shows a toast that dismisses itself', (tester) async {
      var autoClosed = 0;
      await tester.pumpWidget(
        app(
          opener((c) {
            RubberSonner.show(
              c,
              'Event has been created',
              description: 'Sunday, December 03, 2023 at 9:00 AM',
              duration: const Duration(seconds: 2),
              onAutoClose: () => autoClosed++,
            );
          }),
        ),
      );
      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(find.text('Event has been created'), findsOneWidget);
      final r = tester.getRect(find.text('Event has been created'));
      expect(r.left, greaterThan(400));
      expect(r.top, greaterThan(450));
      expect(RubberSonner.ids, hasLength(1));

      await frames(tester, 40);
      expect(find.text('Event has been created'), findsNothing);
      expect(autoClosed, 1);
      expect(RubberSonner.ids, isEmpty);
    });

    testWidgets('action runs its callback and dismisses the toast', (
      tester,
    ) async {
      var undone = 0;
      var dismissed = 0;
      await tester.pumpWidget(
        app(
          opener((c) {
            RubberSonner.success(
              c,
              'Saved',
              action: RubberSonnerAction(
                label: 'Undo',
                onPressed: () => undone++,
              ),
              onDismissed: () => dismissed++,
            );
          }),
        ),
      );
      await tester.tap(find.text('Open'));
      await frames(tester);
      expect(
        find.byWidgetPredicate(
          (w) => w is RubberIcon && w.icon == RubberIcons.circleCheck,
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Undo'));
      await frames(tester);
      expect(undone, 1);
      expect(dismissed, 1);
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('promise turns a loading toast into a success toast', (
      tester,
    ) async {
      final completer = Completer<String>();
      await tester.pumpWidget(
        app(
          opener((c) {
            RubberSonner.promise<String>(
              c,
              completer.future,
              loading: 'Loading...',
              success: (name) => '$name has been added',
              error: (_) => 'Error',
            );
          }),
        ),
      );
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

    testWidgets('promise errors become error toasts; dismiss(id) removes one', (
      tester,
    ) async {
      final completer = Completer<int>();
      late Object other;
      await tester.pumpWidget(
        app(
          opener((c) {
            RubberSonner.promise<int>(
              c,
              completer.future,
              loading: 'Working',
              success: (_) => 'Done',
              error: (e) => 'Failed: $e',
            );
            other = RubberSonner.info(c, 'Heads up');
          }),
        ),
      );
      await tester.tap(find.text('Open'));
      await frames(tester);
      completer.completeError('boom');
      await frames(tester);
      expect(find.text('Failed: boom'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is RubberIcon && w.icon == RubberIcons.circleAlert,
        ),
        findsOneWidget,
      );
      RubberSonner.dismiss(other);
      await frames(tester);
      expect(find.text('Heads up'), findsNothing);
      expect(find.text('Failed: boom'), findsOneWidget);
      await clearToasts(tester);
    });

    testWidgets('swiping right dismisses, a short swipe snaps back', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          opener(
            (c) => RubberSonner.show(
              c,
              'Swipe me',
              duration: RubberSonner.forever,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await frames(tester);
      final rest = tester.getRect(find.text('Swipe me'));
      await tester.drag(find.text('Swipe me'), const Offset(40, 0));
      await frames(tester);
      expect(
        tester.getRect(find.text('Swipe me')).left,
        moreOrLessEquals(rest.left, epsilon: 1),
      );

      await tester.drag(find.text('Swipe me'), const Offset(-60, 0));
      await frames(tester);
      expect(
        tester.getRect(find.text('Swipe me')).left,
        moreOrLessEquals(rest.left, epsilon: 1),
      );

      await tester.drag(find.text('Swipe me'), const Offset(220, 0));
      await frames(tester);
      expect(find.text('Swipe me'), findsNothing);
      expect(RubberSonner.ids, isEmpty);
    });

    testWidgets('hovering pauses the timer and fans the pile out', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          opener((c) {
            for (final name in ['First', 'Second', 'Third']) {
              RubberSonner.show(c, name, duration: const Duration(seconds: 2));
            }
          }),
        ),
      );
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
      expect(RubberSonner.ids, hasLength(3));

      await mouse.moveTo(const Offset(5, 5));
      await frames(tester, 60);
      expect(RubberSonner.ids, isEmpty);
      expect(find.text('Third'), findsNothing);
      await mouse.removePointer();
    });

    testWidgets('toasts use the theme of the context that showed them', (
      tester,
    ) async {
      await tester.pumpWidget(
        RubberApp(
          theme: RubberThemeData.light(alive: false),
          home: RubberTheme(
            data: RubberThemeData.dark(alive: false),
            child: Center(
              child: opener((c) => RubberSonner.show(c, 'Dark toast')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await frames(tester);
      final body = tester.widget<RubberBody>(
        find
            .ancestor(
              of: find.text('Dark toast'),
              matching: find.byType(RubberBody),
            )
            .first,
      );
      expect(body.color, RubberThemeData.dark(alive: false).surface);
      await clearToasts(tester);
    });

    testWidgets('custom toasts, positions and the visible limit', (
      tester,
    ) async {
      RubberSonner.config = const RubberToasterConfig(
        position: RubberSonnerPosition.topCenter,
        visibleToasts: 2,
      );
      await tester.pumpWidget(
        app(
          opener((c) {
            for (var i = 0; i < 4; i++) {
              RubberSonner.custom(
                c,
                builder: (context, dismiss) => Text('Custom $i'),
                padding: const EdgeInsets.all(16),
              );
            }
          }),
        ),
      );
      await tester.tap(find.text('Open'));
      await frames(tester);
      final r = tester.getRect(find.text('Custom 3'));
      expect(r.top, lessThan(100));
      expect((r.center.dx - 400).abs(), lessThan(200));
      expect(RubberSonner.ids, hasLength(4));
      // Only the two newest are visible.
      double opacityOf(String text) => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text(text),
                  matching: find.byWidgetPredicate((w) => w is Opacity),
                )
                .last,
          )
          .opacity;
      expect(opacityOf('Custom 3'), greaterThan(0.9));
      expect(opacityOf('Custom 0'), lessThan(0.05));
      await clearToasts(tester);
    });
  });

  group('Toast', () {
    testWidgets('shows one legacy toast at a time and runs its action', (
      tester,
    ) async {
      var retried = 0;
      await tester.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              opener(
                (c) => RubberToast.show(
                  c,
                  title: 'Scheduled: Catch up',
                  description: 'Friday at 5:57 PM',
                ),
                label: 'One',
              ),
              opener(
                (c) => RubberToast.show(
                  c,
                  title: 'Uh oh! Something went wrong.',
                  description: 'There was a problem with your request.',
                  variant: RubberToastVariant.destructive,
                  action: RubberToastAction(
                    label: 'Try again',
                    onPressed: () => retried++,
                  ),
                ),
                label: 'Two',
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('One'));
      await frames(tester);
      expect(find.text('Scheduled: Catch up'), findsOneWidget);

      await tester.tap(find.text('Two'));
      await frames(tester);
      expect(find.text('Scheduled: Catch up'), findsNothing);
      expect(find.text('Uh oh! Something went wrong.'), findsOneWidget);
      final body = tester.widget<RubberBody>(
        find
            .ancestor(
              of: find.text('Uh oh! Something went wrong.'),
              matching: find.byType(RubberBody),
            )
            .first,
      );
      expect(body.color, RubberColor.cherry);

      await tester.tap(find.text('Try again'));
      await frames(tester);
      expect(retried, 1);
      expect(find.text('Uh oh! Something went wrong.'), findsNothing);
    });

    testWidgets('dismisses after its duration and via its close button', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              opener(
                (c) => RubberToast.show(
                  c,
                  description: 'Your message has been sent.',
                  duration: const Duration(seconds: 1),
                ),
                label: 'Short',
              ),
              opener(
                (c) => RubberToast.show(
                  c,
                  description: 'Stays a while.',
                  duration: const Duration(seconds: 30),
                ),
                label: 'Long',
              ),
            ],
          ),
        ),
      );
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
      expect(RubberSonner.ids, isEmpty);
    });
  });

  group('Sidebar', () {
    Widget sidebarApp({
      double width = 720,
      String active = 'Models',
      ValueChanged<String>? onSelect,
      bool? collapsed,
    }) {
      RubberSidebarItem item(
        String label, {
        List<Widget> items = const [],
        bool enabled = true,
      }) => RubberSidebarItem(
        label: label,
        icon: const RubberIcon(RubberIcons.layers),
        active: active == label,
        enabled: enabled,
        onPressed: () => onSelect?.call(label),
        items: items,
      );
      return app(
        SizedBox(
          width: width,
          height: 500,
          child: RubberSidebarLayout(
            collapsed: collapsed,
            sidebar: RubberSidebar(
              header: const RubberSidebarItem(
                label: 'Acme Inc',
                subtitle: 'Enterprise',
                size: RubberSidebarItemSize.lg,
              ),
              footer: const RubberSidebarItem(
                label: 'shadcn',
                subtitle: 'm@example.com',
                size: RubberSidebarItemSize.lg,
              ),
              children: [
                RubberSidebarGroup(
                  label: 'Platform',
                  children: [
                    item(
                      'Playground',
                      items: [
                        RubberSidebarItem(
                          label: 'History',
                          active: active == 'History',
                          onPressed: () => onSelect?.call('History'),
                        ),
                        RubberSidebarItem(
                          label: 'Starred',
                          active: active == 'Starred',
                        ),
                      ],
                    ),
                    item('Models'),
                    item('Disabled', enabled: false),
                  ],
                ),
                const RubberSidebarGroup(
                  label: 'Projects',
                  collapsible: true,
                  children: [RubberSidebarItem(label: 'Design Engineering')],
                ),
              ],
            ),
            child: const Align(
              alignment: Alignment.topLeft,
              child: RubberSidebarTrigger(),
            ),
          ),
        ),
      );
    }

    double sidebarWidth(WidgetTester tester) =>
        tester.getSize(find.byType(RubberSidebar)).width;

    testWidgets(
      'items fire, disabled items do not, the blob follows the active item',
      (tester) async {
        final selected = <String>[];
        await tester.pumpWidget(sidebarApp(onSelect: selected.add));
        await frames(tester);
        expect(find.text('Platform'), findsOneWidget);
        expect(find.text('Acme Inc'), findsOneWidget);
        expect(
          tester.widget<RubberIndicator>(find.byType(RubberIndicator)).active,
          isNotNull,
        );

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
      },
    );

    testWidgets('an active sub-item opens its parent and owns the blob', (
      tester,
    ) async {
      await tester.pumpWidget(sidebarApp(active: 'History'));
      await frames(tester);
      expect(find.text('History'), findsOneWidget);
      final indicator = tester.widget<RubberIndicator>(
        find.byType(RubberIndicator),
      );
      final owner = indicator.active;
      expect(owner, isA<State>());
      expect(
        (owner! as State).widget,
        isA<RubberSidebarItem>().having((w) => w.label, 'label', 'History'),
      );
    });

    testWidgets('the trigger and Ctrl+B collapse it to an icon rail', (
      tester,
    ) async {
      await tester.pumpWidget(sidebarApp());
      await frames(tester);
      expect(sidebarWidth(tester), moreOrLessEquals(256, epsilon: 1));

      await tester.tap(find.byType(RubberSidebarTrigger));
      await frames(tester);
      expect(sidebarWidth(tester), moreOrLessEquals(64, epsilon: 1));
      expect(tester.takeException(), isNull);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await frames(tester);
      expect(sidebarWidth(tester), moreOrLessEquals(256, epsilon: 1));
    });

    testWidgets(
      'in the rail a custom header keeps its layout and items without an icon fold away',
      (tester) async {
        await tester.pumpWidget(
          app(
            const SizedBox(
              width: 900,
              height: 500,
              child: RubberSidebarLayout(
                defaultCollapsed: true,
                sidebar: RubberSidebar(
                  header: Row(
                    children: [
                      Text('Brand'),
                      SizedBox(width: 8),
                      Expanded(child: Text('A caption that wraps')),
                    ],
                  ),
                  footer: Text('Footer note'),
                  children: [
                    RubberSidebarGroup(
                      label: 'Pages',
                      collapsible: true,
                      initiallyExpanded: false,
                      children: [
                        RubberSidebarItem(
                          label: 'Home',
                          icon: RubberIcon(RubberIcons.layers),
                        ),
                        RubberSidebarItem(label: 'About', active: true),
                      ],
                    ),
                  ],
                ),
                child: SizedBox(),
              ),
            ),
          ),
        );
        await frames(tester);
        expect(tester.takeException(), isNull);
        expect(sidebarWidth(tester), moreOrLessEquals(64, epsilon: 1));
        // Laid out full width (one line each) and clipped, not squeezed.
        expect(tester.getSize(find.text('Brand')).height, lessThan(30));
        expect(tester.getSize(find.text('Footer note')).height, lessThan(30));
        double height(String label) => tester
            .getSize(
              find.ancestor(
                of: find.text(label),
                matching: find.byType(RubberSidebarItem),
              ),
            )
            .height;
        // The rail hides the group label, so its icon shows although the group
        // is folded; the item without an icon folds away and lets go of the blob.
        expect(height('Home'), greaterThan(30));
        expect(height('About'), lessThan(1));
        expect(
          tester.widget<RubberIndicator>(find.byType(RubberIndicator)).active,
          isNull,
        );

        tester
            .state<RubberSidebarLayoutState>(find.byType(RubberSidebarLayout))
            .toggle();
        await frames(tester);
        expect(sidebarWidth(tester), moreOrLessEquals(256, epsilon: 1));
        expect(
          find.text('Home'),
          findsNothing,
        ); // the folded group is folded again
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('controlled collapsed state reports changes', (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 700,
            height: 400,
            child: StatefulBuilder(
              builder: (context, setState) => RubberSidebarLayout(
                collapsed: changes.isNotEmpty && changes.last,
                onCollapsedChanged: (v) => setState(() => changes.add(v)),
                sidebar: const RubberSidebar(
                  children: [RubberSidebarItem(label: 'Home')],
                ),
                child: const RubberSidebarTrigger(),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(RubberSidebarTrigger));
      await frames(tester);
      expect(changes, [true]);
      expect(sidebarWidth(tester), moreOrLessEquals(64, epsilon: 1));
    });

    testWidgets('narrow layouts open the sidebar as an overlay', (
      tester,
    ) async {
      await tester.pumpWidget(sidebarApp(width: 420));
      await frames(tester);
      expect(find.byType(RubberSidebar), findsNothing);
      await tester.tap(find.byType(RubberSidebarTrigger));
      await frames(tester);
      expect(find.byType(RubberSidebar), findsOneWidget);
      expect(find.text('Models'), findsOneWidget);
      await tester.tapAt(const Offset(440, 300));
      await frames(tester);
      expect(find.byType(RubberSidebar), findsNothing);
    });
  });
}
