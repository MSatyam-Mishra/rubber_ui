import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui_docs/src/app.dart';
import 'package:rubber_ui_docs/src/registry.dart';
import 'package:rubber_ui_docs/src/settings.dart';

/// Opens every page of the site and lets it run for a moment: each page,
/// its live examples and its API tables must build and lay out cleanly.
void main() {
  Future<void> open(WidgetTester tester, DocPage page, Size size, {bool dark = false}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(DocsApp(initialSlug: page.slug, initialSettings: DocsSettings(dark: dark)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(page.title), findsWidgets);
    // Unmount, then let the timers of the live demos run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  group('desktop', () {
    for (final page in docPages) {
      testWidgets(page.slug, (tester) => open(tester, page, const Size(1440, 900)));
    }
  });

  group('phone', () {
    for (final slug in ['introduction', 'theming', 'components', 'components/data-table', 'components/sidebar']) {
      testWidgets(slug, (tester) => open(tester, pageForSlug(slug)!, const Size(390, 844), dark: true));
    }
  });
}
