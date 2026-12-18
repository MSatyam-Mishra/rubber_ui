import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slime_ui/src/components/switch.dart';
import 'package:slime_ui/src/foundation/slime_app.dart';
import 'package:slime_ui/src/foundation/slime_body.dart';
import 'package:slime_ui/src/foundation/slime_color.dart';
import 'package:slime_ui/src/foundation/slime_painter.dart';
import 'package:slime_ui/src/foundation/slime_theme.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

List<SlimeColor> rubbers(SlimeThemeData t) =>
    [t.primary, t.secondary, t.surface, t.info, t.success, t.warning, t.destructive];

void main() {
  group('SlimeColor solid mode', () {
    test('solid() is one flat color with derived lighting', () {
      final c = SlimeColor.solid(const Color(0xFF4FA3FF));
      expect(c.isSolid, isTrue);
      expect(c.colors.first, const Color(0xFF4FA3FF));
      expect(c.rim.computeLuminance(), greaterThan(c.colors.first.computeLuminance()));
      expect(c.deep.computeLuminance(), lessThan(c.colors.first.computeLuminance()));
    });

    test('toSolid() flattens a gradient and keeps everything else', () {
      final flat = SlimeColor.ocean.toSolid();
      expect(SlimeColor.ocean.isSolid, isFalse);
      expect(flat.isSolid, isTrue);
      expect(flat.colors.first, SlimeColor.ocean.base);
      expect(flat.rim, SlimeColor.ocean.rim);
      expect(flat.on, SlimeColor.ocean.on);
      expect(SlimeColor.ocean.toSolid(const Color(0xFF123456)).colors.first, const Color(0xFF123456));
      expect(identical(flat.toSolid(), flat), isTrue);
    });
  });

  group('SlimeScheme', () {
    test('the default holo theme is unchanged', () {
      final light = SlimeThemeData.light();
      expect(light.background, const Color(0xFFF2F0FA));
      expect(light.primary, SlimeColor.holo);
      expect(light.surface, SlimeColor.frost);
      expect(light.gradient, isTrue);
      final dark = SlimeThemeData.dark();
      expect(dark.background, const Color(0xFF0D0B18));
      expect(dark.surface, SlimeColor.nebula);
      expect(SlimeThemeData.light(scheme: SlimeScheme.holo), light);
    });

    test('every scheme gives a distinct, readable theme in light and dark', () {
      final primaries = <SlimeColor>{};
      for (final scheme in SlimeScheme.values) {
        for (final t in [SlimeThemeData.light(scheme: scheme), SlimeThemeData.dark(scheme: scheme)]) {
          final name = '${scheme.label} ${t.brightness.name}';
          expect(contrast(t.foreground, t.background), greaterThan(10), reason: '$name text');
          expect(contrast(t.mutedForeground, t.background), greaterThan(4.5), reason: '$name muted text');
          expect(contrast(t.primary.on, t.primary.colors.first), greaterThan(4.5), reason: '$name primary ink');
          expect(contrast(t.surface.on, t.surface.colors.first), greaterThan(7), reason: '$name surface ink');
          expect(contrast(t.secondary.on, t.secondary.colors.first), greaterThan(4.5), reason: '$name secondary ink');
          if (t.glow) {
            expect(t.background.computeLuminance(), lessThan(0.02), reason: '$name page');
          } else {
            expect(t.background.computeLuminance(), greaterThan(0.8), reason: '$name page');
          }
        }
        primaries.add(SlimeThemeData.light(scheme: scheme).primary);
      }
      expect(primaries.length, SlimeScheme.values.length);
    });

    test('a scheme tints the page towards its hue', () {
      final ocean = HSLColor.fromColor(SlimeThemeData.light(scheme: SlimeScheme.ocean).background).hue;
      final sunset = HSLColor.fromColor(SlimeThemeData.light(scheme: SlimeScheme.sunset).background).hue;
      expect(ocean, closeTo(HSLColor.fromColor(SlimeScheme.ocean.seed).hue, 6));
      expect(sunset, closeTo(HSLColor.fromColor(SlimeScheme.sunset.seed).hue, 6));
    });

    test('primary overrides just the accent rubber', () {
      final t = SlimeThemeData.dark(scheme: SlimeScheme.mint, primary: SlimeColor.cherry);
      expect(t.primary, SlimeColor.cherry);
      expect(t.background, SlimeThemeData.dark(scheme: SlimeScheme.mint).background);
    });
  });

  group('gradient: false', () {
    test('flattens every rubber in the theme', () {
      for (final scheme in SlimeScheme.values) {
        final t = SlimeThemeData.light(scheme: scheme, gradient: false);
        expect(t.gradient, isFalse);
        for (final c in rubbers(t)) {
          expect(c.isSolid, isTrue, reason: scheme.label);
        }
      }
      expect(SlimeThemeData.dark(gradient: false).resolve(SlimeColor.ocean).isSolid, isTrue);
      expect(SlimeThemeData.dark().resolve(SlimeColor.ocean), SlimeColor.ocean);
    });

    testWidgets('also flattens colors given to a single component', (tester) async {
      Future<SlimePainter> paintOf(bool gradient) async {
        await tester.pumpWidget(SlimeApp(
          theme: SlimeThemeData.light(alive: false, gradient: gradient),
          home: const Center(child: SizedBox(width: 120, height: 60, child: SlimeBody(color: SlimeColor.honey))),
        ));
        await tester.pump(const Duration(milliseconds: 50));
        final paint = tester.widget<CustomPaint>(
          find.descendant(of: find.byType(SlimeBody), matching: find.byType(CustomPaint)).first,
        );
        return paint.painter! as SlimePainter;
      }

      expect((await paintOf(true)).color.isSolid, isFalse);
      expect((await paintOf(false)).color.isSolid, isTrue);

      // A component with its own painter (the switch's fill) follows too.
      await tester.pumpWidget(SlimeApp(
        theme: SlimeThemeData.dark(alive: false, gradient: false),
        home: Center(child: SlimeSwitch(value: true, color: SlimeColor.lime, onChanged: (_) {})),
      ));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });
  });

  group('fromSeed', () {
    test('tints a whole theme from one color, in either brightness', () {
      final light = SlimeThemeData.fromSeed(const Color(0xFF14B8A6));
      final dark = SlimeThemeData.fromSeed(const Color(0xFF14B8A6), brightness: Brightness.dark, gradient: false);
      expect(light.brightness, Brightness.light);
      expect(dark.glow, isTrue);
      expect(dark.primary.isSolid, isTrue);
      expect(HSLColor.fromColor(light.primary.colors.first).hue, closeTo(HSLColor.fromColor(const Color(0xFF14B8A6)).hue, 2));
      expect(contrast(light.foreground, light.background), greaterThan(10));
      expect(contrast(dark.foreground, dark.background), greaterThan(10));
    });

    test('a grey seed gives a grey theme', () {
      final t = SlimeThemeData.fromSeed(const Color(0xFF808080));
      expect(HSLColor.fromColor(t.background).saturation, lessThan(0.02));
      expect(HSLColor.fromColor(t.surface.colors.first).saturation, lessThan(0.02));
    });

    test('an accent sets where the primary gradient travels', () {
      final t = SlimeThemeData.fromSeed(const Color(0xFFFF8A4C), accent: const Color(0xFF3D8BFF));
      expect(HSLColor.fromColor(t.primary.colors[1]).hue, closeTo(HSLColor.fromColor(const Color(0xFF3D8BFF)).hue, 2));
    });
  });
}
