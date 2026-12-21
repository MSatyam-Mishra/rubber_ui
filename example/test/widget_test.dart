import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/rubber_ui.dart';
import 'package:rubber_ui_example/demos/registry.dart';
import 'package:rubber_ui_example/main.dart';

void main() {
  testWidgets('gallery opens on the overview', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ShowcaseApp());
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Rubber UI'), findsOneWidget);
    expect(find.text('Textures & finishes'), findsOneWidget);
  });

  testWidgets('every gallery page builds without errors', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final demo in allDemos) {
      await tester.pumpWidget(
        ShowcaseApp(key: ValueKey(demo.slug), initialDemo: demo.slug),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: 'page ${demo.name} threw');
      expect(
        find.text(demo.description),
        findsOneWidget,
        reason: 'page ${demo.name} did not render',
      );
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('every gallery page builds in a solid, colored light theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const settings = ShowcaseSettings(
      dark: false,
      scheme: RubberScheme.ember,
      gradient: false,
    );
    for (final demo in allDemos) {
      await tester.pumpWidget(
        ShowcaseApp(
          key: ValueKey(demo.slug),
          initialDemo: demo.slug,
          initialSettings: settings,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: 'page ${demo.name} threw');
      expect(
        RubberTheme.of(tester.element(find.text(demo.description)))
            .primary
            .isSolid,
        isTrue,
      );
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
