import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/src/components/switch.dart';
import 'package:rubber_ui/src/foundation/rubber_app.dart';
import 'package:rubber_ui/src/foundation/rubber_body.dart';
import 'package:rubber_ui/src/foundation/rubber_color.dart';
import 'package:rubber_ui/src/foundation/rubber_painter.dart';
import 'package:rubber_ui/src/foundation/rubber_theme.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

List<RubberColor> rubbers(RubberThemeData t) => [
  t.primary,
  t.secondary,
  t.surface,
  t.info,
  t.success,
  t.warning,
  t.destructive,
];

void main() {
  group('RubberColor solid mode', () {
    test('solid() is one flat color with derived lighting', () {
      final c = RubberColor.solid(const Color(0xFF4FA3FF));
      expect(c.isSolid, isTrue);
      expect(c.colors.first, const Color(0xFF4FA3FF));
      expect(
        c.rim.computeLuminance(),
        greaterThan(c.colors.first.computeLuminance()),
      );
      expect(
        c.deep.computeLuminance(),
        lessThan(c.colors.first.computeLuminance()),
      );
    });

    test('toSolid() flattens a gradient and keeps everything else', () {
      final flat = RubberColor.ocean.toSolid();
      expect(RubberColor.ocean.isSolid, isFalse);
      expect(flat.isSolid, isTrue);
      expect(flat.colors.first, RubberColor.ocean.base);
      expect(flat.rim, RubberColor.ocean.rim);
      expect(flat.on, RubberColor.ocean.on);
      expect(
        RubberColor.ocean.toSolid(const Color(0xFF123456)).colors.first,
        const Color(0xFF123456),
      );
      expect(identical(flat.toSolid(), flat), isTrue);
    });
  });

  group('RubberScheme', () {
    test('the default scheme is royal, and keeps its gradient exactly', () {
      final light = RubberThemeData.light();
      expect(light, RubberThemeData.light(scheme: RubberScheme.royal));
      expect(light.primary.colors, RubberScheme.royal.colors);
      expect(RubberThemeData.dark().primary, light.primary);
      expect(light.gradient, isTrue);
    });

    test('RubberColor.gradient keeps the stops and picks readable ink', () {
      const stops = [Color(0xFF363795), Color(0xFF005C97)];
      final c = RubberColor.gradient(stops);
      expect(c.colors, stops);
      expect(c.on, const Color(0xFFFFFFFF));
      expect(
        RubberColor.gradient(const [Color(0xFFFFDDE1), Color(0xFFEE9CA7)]).on
            .computeLuminance(),
        lessThan(0.05),
      );
      expect(
        c.rim.computeLuminance(),
        greaterThan(stops.first.computeLuminance()),
      );
      expect(
        c.deep.computeLuminance(),
        lessThan(stops.last.computeLuminance()),
      );
    });

    test('every scheme gives a distinct, readable theme in light and dark', () {
      final primaries = <RubberColor>{};
      for (final scheme in RubberScheme.values) {
        for (final t in [
          RubberThemeData.light(scheme: scheme),
          RubberThemeData.dark(scheme: scheme),
        ]) {
          final name = '${scheme.label} ${t.brightness.name}';
          expect(
            contrast(t.foreground, t.background),
            greaterThan(10),
            reason: '$name text',
          );
          expect(
            contrast(t.mutedForeground, t.background),
            greaterThan(4.5),
            reason: '$name muted text',
          );
          // The ink sits in the middle of the rubber; some gradients run from
          // dark to light, so only the middle has to read well.
          final c = t.primary.colors;
          final middle = Color.lerp(
            c[(c.length - 1) ~/ 2],
            c[c.length ~/ 2],
            0.5,
          )!;
          expect(
            contrast(t.primary.on, middle),
            greaterThan(3.3),
            reason: '$name primary ink',
          );
          expect(
            contrast(t.surface.on, t.surface.colors.first),
            greaterThan(7),
            reason: '$name surface ink',
          );
          expect(
            contrast(t.secondary.on, t.secondary.colors.first),
            greaterThan(4.5),
            reason: '$name secondary ink',
          );
          if (t.glow) {
            expect(
              t.background.computeLuminance(),
              lessThan(0.02),
              reason: '$name page',
            );
          } else {
            expect(
              t.background.computeLuminance(),
              greaterThan(0.8),
              reason: '$name page',
            );
          }
        }
        primaries.add(RubberThemeData.light(scheme: scheme).primary);
      }
      expect(primaries.length, RubberScheme.values.length);
    });

    test('a scheme tints the page towards its hue', () {
      for (final scheme in [
        RubberScheme.cobalt,
        RubberScheme.ember,
        RubberScheme.teal,
      ]) {
        final page = HSLColor.fromColor(
          RubberThemeData.light(scheme: scheme).background,
        ).hue;
        expect(
          page,
          closeTo(HSLColor.fromColor(scheme.seed).hue, 6),
          reason: scheme.label,
        );
      }
    });

    test('a grey end of a gradient does not tint the theme', () {
      final steel = RubberThemeData.light(scheme: RubberScheme.steel);
      for (final c in steel.surface.colors) {
        final hue = HSLColor.fromColor(c).hue;
        expect(hue, inInclusiveRange(180, 260), reason: 'steel surface $c');
      }
    });

    test('primary overrides just the accent rubber', () {
      final t = RubberThemeData.dark(
        scheme: RubberScheme.fern,
        primary: RubberColor.cherry,
      );
      expect(t.primary, RubberColor.cherry);
      expect(
        t.background,
        RubberThemeData.dark(scheme: RubberScheme.fern).background,
      );
    });
  });

  group('gradient: false', () {
    test('flattens every rubber in the theme', () {
      for (final scheme in RubberScheme.values) {
        final t = RubberThemeData.light(scheme: scheme, gradient: false);
        expect(t.gradient, isFalse);
        for (final c in rubbers(t)) {
          expect(c.isSolid, isTrue, reason: scheme.label);
        }
      }
      expect(
        RubberThemeData.dark(gradient: false)
            .resolve(RubberColor.ocean)
            .isSolid,
        isTrue,
      );
      expect(
        RubberThemeData.dark().resolve(RubberColor.ocean),
        RubberColor.ocean,
      );
    });

    testWidgets('also flattens colors given to a single component', (
      tester,
    ) async {
      Future<RubberPainter> paintOf(bool gradient) async {
        await tester.pumpWidget(
          RubberApp(
            theme: RubberThemeData.light(alive: false, gradient: gradient),
            home: const Center(
              child: SizedBox(
                width: 120,
                height: 60,
                child: RubberBody(color: RubberColor.honey),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        final paint = tester.widget<CustomPaint>(
          find
              .descendant(
                of: find.byType(RubberBody),
                matching: find.byType(CustomPaint),
              )
              .first,
        );
        return paint.painter! as RubberPainter;
      }

      expect((await paintOf(true)).color.isSolid, isFalse);
      expect((await paintOf(false)).color.isSolid, isTrue);

      // A component with its own painter (the switch's fill) follows too.
      await tester.pumpWidget(
        RubberApp(
          theme: RubberThemeData.dark(alive: false, gradient: false),
          home: Center(
            child: RubberSwitch(
              value: true,
              color: RubberColor.lime,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });
  });

  group('fromSeed', () {
    test('tints a whole theme from one color, in either brightness', () {
      final light = RubberThemeData.fromSeed(const Color(0xFF14B8A6));
      final dark = RubberThemeData.fromSeed(
        const Color(0xFF14B8A6),
        brightness: Brightness.dark,
        gradient: false,
      );
      expect(light.brightness, Brightness.light);
      expect(dark.glow, isTrue);
      expect(dark.primary.isSolid, isTrue);
      expect(
        HSLColor.fromColor(light.primary.colors.first).hue,
        closeTo(HSLColor.fromColor(const Color(0xFF14B8A6)).hue, 2),
      );
      expect(contrast(light.foreground, light.background), greaterThan(10));
      expect(contrast(dark.foreground, dark.background), greaterThan(10));
    });

    test('a grey seed gives a grey theme', () {
      final t = RubberThemeData.fromSeed(const Color(0xFF808080));
      expect(HSLColor.fromColor(t.background).saturation, lessThan(0.02));
      expect(
        HSLColor.fromColor(t.surface.colors.first).saturation,
        lessThan(0.02),
      );
    });

    test('an accent sets where the primary gradient travels', () {
      final t = RubberThemeData.fromSeed(
        const Color(0xFFFF8A4C),
        accent: const Color(0xFF3D8BFF),
      );
      expect(
        HSLColor.fromColor(t.primary.colors[1]).hue,
        closeTo(HSLColor.fromColor(const Color(0xFF3D8BFF)).hue, 2),
      );
    });
  });
}
