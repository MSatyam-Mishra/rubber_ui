import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/rubber_ui.dart';

/// Runs the simulation for [seconds] at 60 fps; returns whether it was still moving.
bool run(RubberSim sim, double seconds) {
  var moving = true;
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    moving = sim.step(1 / 60);
  }
  return moving;
}

Widget app(Widget child, {RubberThemeData? theme}) => RubberApp(
  theme: theme ?? RubberThemeData.light(alive: false),
  home: Center(child: SizedBox(width: 500, child: child)),
);

void main() {
  group('RubberSim', () {
    late RubberSim sim;
    setUp(() => sim = RubberSim(seed: 1)..layout(const Size(200, 80), 16));

    test('starts at rest with the rounded-rect outline', () {
      final b = sim.outline.getBounds();
      expect(b.left, closeTo(0, 0.5));
      expect(b.right, closeTo(200, 0.5));
      expect(b.bottom, closeTo(80, 0.5));
      expect(run(sim, 0.2), isFalse);
    });

    test('jiggle wobbles, then settles back to rest', () {
      sim.jiggle();
      expect(sim.step(1 / 60), isTrue);
      run(sim, 0.1);
      final wobbling = sim.outline.getBounds();
      expect(wobbling.width != 200 || wobbling.height != 80, isTrue);
      expect(run(sim, 6), isFalse, reason: 'should come to rest');
      expect(sim.outline.getBounds().right, closeTo(200, 0.1));
      expect(sim.scaleY, closeTo(1, 1e-3));
    });

    test('dragging past an edge stretches the rubber toward the pointer', () {
      sim.pointerDown(const Offset(190, 40));
      sim.pointerMove(const Offset(250, 40));
      run(sim, 0.6);
      expect(sim.outline.getBounds().right, greaterThan(222));
      sim.pointerUp();
      expect(run(sim, 6), isFalse);
      expect(sim.outline.getBounds().right, closeTo(200, 0.1));
    });

    test('pulling too far snaps back on its own', () {
      sim.pointerDown(const Offset(190, 40));
      sim.pointerMove(const Offset(500, 40));
      run(sim, 3);
      expect(sim.outline.getBounds().right, lessThan(206));
    });

    test('pressing squashes the body', () {
      sim.pointerDown(const Offset(100, 40));
      run(sim, 0.5);
      expect(sim.scaleY, lessThan(1));
      expect(sim.scaleX, greaterThan(1));
    });

    test('growing makes the far edge trail behind', () {
      sim.layout(const Size(200, 120), 16);
      expect(sim.outline.getBounds().bottom, lessThan(120));
      expect(run(sim, 6), isFalse);
      expect(sim.outline.getBounds().bottom, closeTo(120, 0.1));
    });
  });

  group('RubberColor', () {
    test('twoTone keeps both ends', () {
      final c = RubberColor.twoTone(
        const Color(0xFFFF0000),
        const Color(0xFF0000FF),
      );
      expect(c.colors.first, const Color(0xFFFF0000));
      expect(c.colors.last, const Color(0xFF0000FF));
    });

    test('pick is stable', () {
      expect(RubberColor.pick('Ada'), RubberColor.pick('Ada'));
    });
  });

  testWidgets('accordion toggles in single mode', (tester) async {
    await tester.pumpWidget(
      app(
        const RubberAccordion(
          items: [
            RubberAccordionItem(
              value: 'a',
              title: Text('A'),
              content: Text('Content A'),
            ),
            RubberAccordionItem(
              value: 'b',
              title: Text('B'),
              content: Text('Content B'),
            ),
          ],
        ),
      ),
    );
    expect(find.text('Content A'), findsNothing);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(find.text('Content A'), findsOneWidget);
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(find.text('Content A'), findsNothing);
    expect(find.text('Content B'), findsOneWidget);
  });

  testWidgets('alert dialog returns the chosen action', (tester) async {
    bool? result;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => RubberPressable(
            onPressed: () async {
              result = await showRubberAlertDialog<bool>(
                context: context,
                builder: (_) => const RubberAlertDialog(
                  title: Text('Sure?'),
                  actions: [
                    RubberAlertDialogCancel(child: Text('Cancel')),
                    RubberAlertDialogAction(child: Text('Continue')),
                  ],
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Sure?'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Sure?'), findsNothing);
    expect(result, isTrue);
  });

  testWidgets('aspect ratio sizes its child and springs to a new ratio', (
    tester,
  ) async {
    Widget build(double r) =>
        app(RubberAspectRatio(ratio: r, child: const SizedBox()));
    await tester.pumpWidget(build(2));
    expect(
      tester.getSize(find.byType(RubberAspectRatio)),
      const Size(500, 250),
    );
    await tester.pumpWidget(build(1));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(RubberAspectRatio)),
      const Size(500, 500),
    );
  });

  testWidgets('avatar shows initials and the group caps with +N', (
    tester,
  ) async {
    expect(RubberAvatar.initialsOf('Ada Lovelace'), 'AL');
    expect(RubberAvatar.initialsOf('plato'), 'PL');
    await tester.pumpWidget(
      app(
        const RubberAvatarGroup(
          max: 2,
          children: [
            RubberAvatar(name: 'Ada Lovelace'),
            RubberAvatar(name: 'Bo Kim'),
            RubberAvatar(name: 'Cy Li'),
          ],
        ),
      ),
    );
    expect(find.text('AL'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
  });

  testWidgets('every texture paints in every finish, light and dark', (
    tester,
  ) async {
    final custom = RubberTexture.custom(
      (canvas, ctx) => canvas.drawCircle(Offset.zero, 3, Paint()),
    );
    final textures = [
      for (final (_, t) in RubberTexture.builtIns) t,
      custom,
      RubberTexture.layered([RubberTexture.bubbles, RubberTexture.grain]),
    ];
    for (final dark in [false, true]) {
      for (final finish in RubberFinish.values) {
        final base = dark ? RubberThemeData.dark() : RubberThemeData.light();
        await tester.pumpWidget(
          app(
            Wrap(
              children: [
                for (final t in textures)
                  SizedBox(
                    width: 120,
                    height: 70,
                    child: RubberBody(texture: t, finish: finish),
                  ),
                const RubberAvatar(name: 'Ada Lovelace'),
              ],
            ),
            theme: base.copyWith(finish: finish),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      }
    }
  });

  test('wobble presets are ordered from firm to jelly', () {
    expect(RubberWobble.firm.damping, greaterThan(RubberWobble.rubber.damping));
    expect(
      RubberWobble.rubber.damping,
      greaterThan(RubberWobble.jelly.damping),
    );
    expect(RubberWobble.jelly.idle, greaterThan(RubberWobble.rubber.idle));
  });

  testWidgets('alert renders title and description', (tester) async {
    await tester.pumpWidget(
      app(
        const RubberAlert(
          variant: RubberAlertVariant.destructive,
          title: Text('Error'),
          description: Text('Something broke'),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Error'), findsOneWidget);
    expect(find.text('Something broke'), findsOneWidget);
  });
}
