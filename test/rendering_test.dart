import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/rubber_ui.dart';
import 'package:rubber_ui/src/foundation/rubber_clock.dart';
import 'package:rubber_ui/src/foundation/rubber_fade.dart';
import 'package:rubber_ui/src/foundation/rubber_layer.dart';
import 'package:rubber_ui/src/foundation/rubber_skin.dart';

/// Every surface is drawn from a cached image that bends with the rubber.
/// These tests make sure that it looks the same as painting it from scratch,
/// and that nothing is drawn or kept that doesn't need to be.
void main() {
  Widget host(Widget child, {RubberThemeData? theme}) {
    final data = theme ?? RubberThemeData.dark();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: RubberTheme(
        data: data,
        child: ColoredBox(color: data.background, child: child),
      ),
    );
  }

  /// The pixels of [child], drawn at rest or with its right side pulled out.
  Future<List<int>> pixels(
    WidgetTester tester,
    Widget child, {
    RubberThemeData? theme,
    bool pull = false,
  }) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: 320,
            height: 200,
            child: host(Center(child: child), theme: theme),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    TestGesture? gesture;
    if (pull) {
      final rect = tester.getRect(find.byType(RubberBody).first);
      gesture = await tester.startGesture(rect.center);
      await gesture.moveBy(Offset(rect.width / 2 + 16, 10));
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = boundary.toImageSync(pixelRatio: 2);
    final data = await tester.runAsync(image.toByteData);
    image.dispose();
    await gesture?.up();
    await tester.pumpWidget(const SizedBox());
    return data!.buffer.asUint8List();
  }

  double difference(List<int> a, List<int> b) {
    expect(a.length, b.length);
    var sum = 0;
    for (var i = 0; i < a.length; i++) {
      sum += (a[i] - b[i]).abs();
    }
    return sum / a.length;
  }

  Widget body({
    RubberFinish? finish,
    bool inset = false,
    bool clip = false,
    double radius = 16,
    double width = 180,
    RubberTexture texture = RubberTexture.none,
  }) => RubberBody(
    alive: false,
    texture: texture,
    finish: finish,
    inset: inset,
    clipChild: clip,
    borderRadius: radius,
    child: SizedBox(width: width, height: 90),
  );

  group('cached surfaces look like freshly painted ones', () {
    tearDown(() => RubberSkins.enabled = true);

    for (final dark in [true, false]) {
      for (final (name, widget) in [
        for (final finish in RubberFinish.values)
          (finish.name, body(finish: finish)),
        ('inset', body(inset: true)),
        ('clipped', body(clip: true, width: 170)),
        ('sharp corners', body(radius: 3)),
      ]) {
        testWidgets('$name, ${dark ? 'dark' : 'light'}', (tester) async {
          final theme = dark ? RubberThemeData.dark() : RubberThemeData.light();
          for (final pull in [false, true]) {
            RubberSkins.enabled = false;
            final fresh = await pixels(
              tester,
              widget,
              theme: theme,
              pull: pull,
            );
            RubberSkins.enabled = true;
            final before = RubberSkins.bakes;
            final cached = await pixels(
              tester,
              widget,
              theme: theme,
              pull: pull,
            );
            if (!pull) expect(RubberSkins.bakes, before + 1);
            expect(difference(fresh, cached), lessThan(0.8), reason: '$pull');
          }
        });
      }
    }
  });

  testWidgets('a well that clips its content still has its shading', (
    tester,
  ) async {
    final plain = await pixels(tester, body(inset: true));
    final clipped = await pixels(tester, body(inset: true, clip: true));
    expect(difference(plain, clipped), lessThan(0.01));
  });

  testWidgets('surfaces that look the same share one image', (tester) async {
    final before = RubberSkins.bakes;
    await tester.pumpWidget(
      host(
        Wrap(
          children: [
            for (var i = 0; i < 12; i++)
              const RubberBody(
                borderRadius: 11,
                child: SizedBox(width: 61, height: 37),
              ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(RubberSkins.bakes, before + 1);
  });

  testWidgets('a surface that grows is not redrawn at every size', (
    tester,
  ) async {
    Widget sized(double width) => host(
      Center(
        child: RubberBody(child: SizedBox(width: width, height: 53)),
      ),
    );
    await tester.pumpWidget(sized(100));
    final before = RubberSkins.bakes;
    for (var w = 101; w <= 130; w++) {
      await tester.pumpWidget(sized(w.toDouble()));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(RubberSkins.bakes, before);
    // Once it holds still it gets its own image.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(RubberSkins.bakes, before + 1);
  });

  testWidgets('the idle motion rests where nobody can see it', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(
      host(
        SingleChildScrollView(
          controller: scroll,
          child: Column(
            children: [
              SizedBox(key: key, width: 80, height: 40),
              const SizedBox(height: 4000),
            ],
          ),
        ),
      ),
    );
    final idler = _Idler(key);
    RubberClock.add(idler);

    Future<int> beats() async {
      // Whether it can be seen is only checked now and then.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      idler.beats = 0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      return idler.beats;
    }

    // Every second frame.
    expect(await beats(), inInclusiveRange(20, 32));
    scroll.jumpTo(2000);
    expect(await beats(), 0);
    scroll.jumpTo(0);
    expect(await beats(), greaterThan(20));
    RubberClock.remove(idler);
    expect(await beats(), 0);
  });

  testWidgets('RubberFade only takes a layer while it is see-through', (
    tester,
  ) async {
    Future<int> layers(double opacity) async {
      await tester.pumpWidget(
        RubberFade(
          opacity: opacity,
          child: const RepaintBoundary(
            child: ColoredBox(color: Color(0xFF00FF00)),
          ),
        ),
      );
      return tester.layers.whereType<OpacityLayer>().length;
    }

    expect(await layers(1), 0);
    expect(await layers(0.5), 1);
    expect(await layers(1), 0);
    expect(await layers(0), 0);
  });

  testWidgets('only larger content is kept in a layer of its own', (
    tester,
  ) async {
    Future<bool> boundary(int boxes) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RubberContentLayer(
            child: Row(
              children: [
                for (var i = 0; i < boxes; i++)
                  const SizedBox(width: 4, height: 4),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      return tester
          .renderObject<RenderRubberContentLayer>(
            find.byType(RubberContentLayer),
          )
          .isRepaintBoundary;
    }

    expect(await boundary(2), isFalse);
    expect(await boundary(40), isTrue);
    expect(await boundary(2), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every texture and finish paints without errors', (tester) async {
    for (final texture in [
      RubberTexture.glitter,
      RubberTexture.bubbles,
      RubberTexture.sprinkles,
      RubberTexture.polka,
      RubberTexture.stripes,
      RubberTexture.marble,
      RubberTexture.grain,
    ]) {
      final plain = await pixels(tester, body());
      final textured = await pixels(tester, body(texture: texture));
      expect(
        difference(plain, textured),
        greaterThan(0.01),
        reason: '$texture',
      );
    }
  });
}

class _Idler implements RubberIdler {
  _Idler(this.key);

  final GlobalKey key;
  int beats = 0;

  @override
  RenderObject? get idleRenderObject => key.currentContext?.findRenderObject();

  @override
  void idle(double dt) => beats++;
}
