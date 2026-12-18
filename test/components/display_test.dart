import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/src/components/badge.dart';
import 'package:rubber_ui/src/components/button.dart';
import 'package:rubber_ui/src/components/card.dart';
import 'package:rubber_ui/src/components/collapsible.dart';
import 'package:rubber_ui/src/components/empty.dart';
import 'package:rubber_ui/src/components/item.dart';
import 'package:rubber_ui/src/components/progress.dart';
import 'package:rubber_ui/src/components/separator.dart';
import 'package:rubber_ui/src/components/skeleton.dart';
import 'package:rubber_ui/src/components/typography.dart';
import 'package:rubber_ui/src/foundation/rubber_app.dart';
import 'package:rubber_ui/src/foundation/rubber_body.dart';
import 'package:rubber_ui/src/foundation/rubber_icons.dart';
import 'package:rubber_ui/src/foundation/rubber_indicator.dart';
import 'package:rubber_ui/src/foundation/rubber_theme.dart';

Widget app(Widget child, {bool alive = false, bool reduceMotion = false}) =>
    RubberApp(
      theme: RubberThemeData.light(alive: alive),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reduceMotion),
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(padding: const EdgeInsets.all(40), child: child),
          ),
        ),
      ),
    );

Future<void> frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Finder _transformIn(Type type) =>
    find.descendant(of: find.byType(type), matching: find.byType(Transform));

void main() {
  group('RubberBadge', () {
    testWidgets('renders every variant and presses by tap and keyboard', (
      t,
    ) async {
      var taps = 0;
      await t.pumpWidget(
        app(
          Wrap(
            children: [
              for (final v in RubberBadgeVariant.values)
                RubberBadge(variant: v, child: Text(v.name)),
              RubberBadge(
                autofocus: true,
                onPressed: () => taps++,
                leading: const RubberIcon(RubberIcons.check),
                child: const Text('Press'),
              ),
            ],
          ),
        ),
      );
      await frames(t);
      for (final v in RubberBadgeVariant.values) {
        expect(find.text(v.name), findsOneWidget);
      }
      await t.tap(find.text('Press'));
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(t);
      expect(taps, 2);
      expect(t.takeException(), isNull);
    });

    testWidgets('splats when its count changes', (t) async {
      var count = 1;
      late StateSetter set;
      await t.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return RubberBadge(child: Text('$count'));
            },
          ),
        ),
      );
      await frames(t);
      expect(_transformIn(RubberBadge), findsNothing);

      set(() => count = 2);
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      final grown = t
          .widget<Transform>(_transformIn(RubberBadge))
          .transform
          .getMaxScaleOnAxis();
      expect(
        grown,
        greaterThan(1.1),
        reason: 'the badge pops bigger when the count goes up',
      );
      await frames(t);
      expect(
        _transformIn(RubberBadge),
        findsNothing,
        reason: 'and settles back to its size',
      );
      expect(find.text('2'), findsOneWidget);

      // Same content: no bounce.
      set(() {});
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(_transformIn(RubberBadge), findsNothing);
    });

    testWidgets('dot pops in, unless motion is reduced', (t) async {
      await t.pumpWidget(
        app(const RubberBadge.dot(size: 12, semanticLabel: 'New')),
      );
      await t.pump(const Duration(milliseconds: 16));
      expect(_transformIn(RubberBadge), findsOneWidget);
      await frames(t);
      expect(_transformIn(RubberBadge), findsNothing);
      expect(t.getSize(find.byType(RubberBody)), const Size(12, 12));

      await t.pumpWidget(
        app(const RubberBadge.dot(key: ValueKey('b')), reduceMotion: true),
      );
      await t.pump(const Duration(milliseconds: 16));
      expect(_transformIn(RubberBadge), findsNothing);
    });
  });

  group('RubberSkeleton', () {
    testWidgets('sizes itself and keeps shimmering', (t) async {
      await t.pumpWidget(
        app(
          const SizedBox(
            width: 200,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RubberSkeleton.circle(key: ValueKey('circle'), size: 48),
                RubberSkeleton(key: ValueKey('line'), width: 120, height: 14),
                RubberSkeleton(key: ValueKey('fill')),
              ],
            ),
          ),
        ),
      );
      await frames(t, 10);
      expect(
        t.getSize(find.byKey(const ValueKey('circle'))),
        const Size(48, 48),
      );
      expect(
        t.getSize(find.byKey(const ValueKey('line'))),
        const Size(120, 14),
      );
      expect(
        t.getSize(find.byKey(const ValueKey('fill'))),
        const Size(200, 16),
      );
      expect(
        t.binding.hasScheduledFrame,
        isTrue,
        reason: 'the shimmer animates',
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('is still and labelled on request when motion is reduced', (
      t,
    ) async {
      final semantics = t.ensureSemantics();
      await t.pumpWidget(
        app(
          const RubberSkeleton(width: 80, semanticLabel: 'Loading profile'),
          reduceMotion: true,
        ),
      );
      await t.pump();
      await t.pump();
      expect(t.binding.hasScheduledFrame, isFalse);
      expect(find.bySemanticsLabel('Loading profile'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('RubberProgress', () {
    Finder fill() => find
        .descendant(
          of: find.byType(RubberProgress),
          matching: find.byType(RubberBody),
        )
        .last;

    testWidgets('springs to its value with an overshoot and reports it', (
      t,
    ) async {
      final semantics = t.ensureSemantics();
      var value = 0.5;
      late StateSetter set;
      await t.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (context, setState) {
                set = setState;
                return RubberProgress(value: value, semanticLabel: 'Upload');
              },
            ),
          ),
        ),
      );
      await frames(t, 30);
      const inner = 300 - 2 * 16 * 0.17;
      expect(
        t.getSize(fill()).width,
        moreOrLessEquals(inner * 0.5, epsilon: 0.5),
      );
      var data = t.getSemantics(find.byType(RubberProgress)).getSemanticsData();
      expect(data.label, 'Upload');
      expect(data.value, '50%');

      set(() => value = 0.8);
      var widest = 0.0;
      for (var i = 0; i < 80; i++) {
        await t.pump(const Duration(milliseconds: 16));
        final w = t.getSize(fill()).width;
        if (w > widest) widest = w;
      }
      expect(
        widest,
        greaterThan(inner * 0.8 + 2),
        reason: 'the fill overshoots',
      );
      expect(
        t.getSize(fill()).width,
        moreOrLessEquals(inner * 0.8, epsilon: 0.5),
      );
      data = t.getSemantics(find.byType(RubberProgress)).getSemanticsData();
      expect(data.value, '80%');
      semantics.dispose();
    });

    testWidgets('jumps straight to the value when motion is reduced', (
      t,
    ) async {
      await t.pumpWidget(
        app(
          const SizedBox(width: 200, child: RubberProgress(value: 0.25)),
          reduceMotion: true,
        ),
      );
      await t.pump();
      final inner = 200 - 2 * 16 * 0.17;
      expect(
        t.getSize(fill()).width,
        moreOrLessEquals(inner * 0.25, epsilon: 0.5),
      );
    });

    testWidgets('indeterminate blob travels and stretches', (t) async {
      await t.pumpWidget(
        app(const SizedBox(width: 300, child: RubberProgress())),
      );
      var minLeft = double.infinity, maxLeft = -double.infinity;
      var minWidth = double.infinity, maxWidth = 0.0;
      for (var i = 0; i < 130; i++) {
        await t.pump(const Duration(milliseconds: 16));
        final r = t.getRect(fill());
        if (r.left < minLeft) minLeft = r.left;
        if (r.left > maxLeft) maxLeft = r.left;
        if (r.width < minWidth) minWidth = r.width;
        if (r.width > maxWidth) maxWidth = r.width;
      }
      expect(
        maxLeft - minLeft,
        greaterThan(150),
        reason: 'it shuttles across the track',
      );
      expect(
        maxWidth,
        greaterThan(minWidth + 20),
        reason: 'it stretches while it travels',
      );
      expect(t.takeException(), isNull);
    });
  });

  group('Typography', () {
    testWidgets('renders headings, holo text, inline code, quotes and lists', (
      t,
    ) async {
      await t.pumpWidget(
        app(
          SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const RubberHeading('Rubber', holo: true),
                const RubberHeading('Section', level: 2),
                const RubberHeading('Small', level: 4),
                RubberParagraph.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Run '),
                      RubberInlineCode.span('flutter test'),
                      const TextSpan(text: ' first.'),
                    ],
                  ),
                ),
                const RubberLead('Lead'),
                const RubberLarge('Large'),
                const RubberSmall('Small print'),
                const RubberMuted('Muted'),
                const RubberBlockquote('Bounce back.', cite: 'A ball'),
                const RubberList(items: [Text('One'), Text('Two')]),
                const RubberList(
                  ordered: true,
                  items: [Text('First'), Text('Second'), Text('Third')],
                ),
              ],
            ),
          ),
        ),
      );
      await frames(t, 5);
      expect(find.byType(ShaderMask), findsOneWidget);
      expect(
        find.byType(RubberSeparator),
        findsOneWidget,
        reason: 'level 2 has a groove',
      );
      expect(find.byType(RubberInlineCode), findsOneWidget);
      expect(find.text('flutter test'), findsOneWidget);
      expect(find.text('\u2014 A ball'), findsOneWidget);
      expect(find.text('Third'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('RubberEmpty', () {
    testWidgets('shows its content and runs its actions', (t) async {
      var created = 0;
      await t.pumpWidget(
        app(
          SizedBox(
            width: 500,
            child: RubberEmpty(
              outlined: true,
              media: const RubberIcon(RubberIcons.folder),
              title: const Text('No projects yet'),
              description: const Text('Create your first project.'),
              actions: [
                RubberButton(
                  onPressed: () => created++,
                  child: const Text('Create project'),
                ),
              ],
            ),
          ),
        ),
      );
      await frames(t);
      expect(find.text('No projects yet'), findsOneWidget);
      expect(find.text('Create your first project.'), findsOneWidget);
      await t.tap(find.text('Create project'));
      await t.tap(find.byType(RubberIcon)); // splat the blob
      await frames(t);
      expect(created, 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('the blob bobs when the theme is alive', (t) async {
      await t.pumpWidget(
        app(
          const SizedBox(
            width: 400,
            child: RubberEmpty(
              media: RubberIcon(RubberIcons.search),
              title: Text('No results'),
            ),
          ),
          alive: true,
        ),
      );
      final ys = <double>{};
      for (var i = 0; i < 30; i++) {
        await t.pump(const Duration(milliseconds: 60));
        ys.add(t.getRect(find.byType(RubberIcon)).top.roundToDouble());
      }
      expect(ys.length, greaterThan(2));
    });
  });

  group('RubberItem', () {
    testWidgets(
      'pressable item fires by tap and keyboard; trailing buttons keep their taps',
      (t) async {
        var item = 0, button = 0, still = 0;
        await t.pumpWidget(
          app(
            SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RubberItem(
                    autofocus: true,
                    variant: RubberItemVariant.outline,
                    icon: const RubberIcon(RubberIcons.bell),
                    title: const Text('Notifications'),
                    description: const Text('Manage alerts'),
                    trailing: RubberButton(
                      size: RubberButtonSize.sm,
                      onPressed: () => button++,
                      child: const Text('Mute'),
                    ),
                    onPressed: () => item++,
                  ),
                  const RubberItem(
                    title: Text('Static'),
                    description: Text('Not pressable'),
                  ),
                  RubberItem(
                    variant: RubberItemVariant.muted,
                    size: RubberItemSize.sm,
                    title: const Text('Muted'),
                    onPressed: () => still++,
                  ),
                ],
              ),
            ),
          ),
        );
        await frames(t);
        await t.tap(find.text('Notifications'));
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.tap(find.text('Mute'));
        await t.tap(find.text('Static'));
        await t.tap(find.text('Muted'));
        await frames(t);
        expect(item, 2);
        expect(button, 1);
        expect(still, 1);
        expect(t.takeException(), isNull);
      },
    );

    testWidgets(
      'group separates items and slides one highlight to the hovered item',
      (t) async {
        final pressed = <String>[];
        await t.pumpWidget(
          app(
            SizedBox(
              width: 400,
              child: RubberItemGroup(
                children: [
                  for (final name in ['Ada', 'Grace', 'Linus'])
                    RubberItem(
                      key: ValueKey(name),
                      leading: const RubberIcon(RubberIcons.user),
                      title: Text(name),
                      description: Text('$name@example.com'),
                      onPressed: () => pressed.add(name),
                    ),
                ],
              ),
            ),
          ),
        );
        await frames(t);
        final blob = find.descendant(
          of: find.byType(RubberIndicator),
          matching: find.byType(RubberBody),
        );
        expect(find.byType(RubberSeparator), findsNWidgets(2));
        expect(blob, findsNothing);

        final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(t.getCenter(find.text('Grace')));
        await frames(t, 30);
        expect(blob, findsOneWidget);
        final target = t.getRect(find.byKey(const ValueKey('Grace')));
        expect(t.getRect(blob).top, moreOrLessEquals(target.top, epsilon: 1));
        expect(
          t.getRect(blob).height,
          moreOrLessEquals(target.height, epsilon: 1),
        );

        await mouse.moveTo(t.getCenter(find.text('Linus')));
        await frames(t, 30);
        expect(
          t.getRect(blob).top,
          moreOrLessEquals(
            t.getRect(find.byKey(const ValueKey('Linus'))).top,
            epsilon: 1,
          ),
        );

        await mouse.moveTo(const Offset(790, 590));
        await frames(t, 30);
        expect(
          blob,
          findsNothing,
          reason: 'the highlight shrinks away when nothing is hovered',
        );

        await t.tap(find.text('Ada'));
        await frames(t);
        expect(pressed, ['Ada']);
        await mouse.removePointer();
      },
    );
  });

  group('RubberCard', () {
    testWidgets('lays out its sections and presses', (t) async {
      var taps = 0;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await t.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 360,
                child: RubberCard(
                  title: Text('Login'),
                  description: Text('Enter your email'),
                  action: Text('Sign up'),
                  footer: Text('Footer'),
                  child: Text('Content'),
                ),
              ),
              SizedBox(
                width: 360,
                child: RubberCard(
                  focusNode: focus,
                  onPressed: () => taps++,
                  title: const Text('Pressable'),
                ),
              ),
            ],
          ),
        ),
      );
      await frames(t);
      final title = t.getRect(find.text('Login'));
      expect(
        t.getRect(find.text('Sign up')).left,
        greaterThan(title.right),
        reason: 'action sits at the right',
      );
      expect(
        t.getRect(find.text('Content')).top,
        greaterThan(t.getRect(find.text('Enter your email')).bottom),
      );
      expect(
        t.getRect(find.text('Footer')).top,
        greaterThan(t.getRect(find.text('Content')).bottom),
      );

      await t.tap(find.text('Pressable'));
      focus.requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await frames(t);
      expect(taps, 2);
    });
  });

  group('RubberCollapsible', () {
    Widget trigger(BuildContext context, bool open, VoidCallback toggle) =>
        RubberButton(onPressed: toggle, child: Text(open ? 'Hide' : 'Show'));

    testWidgets('uncontrolled: toggles and springs open with an overshoot', (
      t,
    ) async {
      await t.pumpWidget(
        app(
          const SizedBox(
            width: 300,
            child: RubberCollapsible(
              builder: _trigger,
              child: SizedBox(height: 100, child: Text('Secret')),
            ),
          ),
        ),
      );
      await frames(t);
      expect(find.text('Secret'), findsNothing);
      final closed = t.getSize(find.byType(RubberCollapsible)).height;

      await t.tap(find.text('Show'));
      var tallest = 0.0;
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(milliseconds: 16));
        final h = t.getSize(find.byType(RubberCollapsible)).height;
        if (h > tallest) tallest = h;
      }
      await frames(t);
      expect(find.text('Secret'), findsOneWidget);
      expect(find.text('Hide'), findsOneWidget);
      final open = t.getSize(find.byType(RubberCollapsible)).height;
      expect(open, moreOrLessEquals(closed + 100, epsilon: 0.5));
      expect(tallest, greaterThan(open + 3), reason: 'the content overshoots');

      await t.tap(find.text('Hide'));
      await frames(t);
      expect(find.text('Secret'), findsNothing);
    });

    testWidgets('controlled: reports requests and follows the parent', (
      t,
    ) async {
      final requests = <bool>[];
      var open = false;
      var obey = false;
      late StateSetter set;
      await t.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (context, setState) {
                set = setState;
                return RubberCollapsible(
                  open: open,
                  onOpenChanged: (v) {
                    requests.add(v);
                    if (obey) setState(() => open = v);
                  },
                  builder: trigger,
                  child: const Text('Secret'),
                );
              },
            ),
          ),
        ),
      );
      await t.tap(find.text('Show'));
      await frames(t);
      expect(requests, [true]);
      expect(
        find.text('Secret'),
        findsNothing,
        reason: 'the parent did not open it',
      );

      obey = true;
      await t.tap(find.text('Show'));
      await frames(t);
      expect(requests, [true, true]);
      expect(find.text('Secret'), findsOneWidget);

      set(() => open = false);
      await frames(t);
      expect(find.text('Secret'), findsNothing);
    });
  });
}

Widget _trigger(BuildContext context, bool open, VoidCallback toggle) =>
    RubberButton(onPressed: toggle, child: Text(open ? 'Hide' : 'Show'));
