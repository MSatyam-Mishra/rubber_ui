import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/rubber_ui.dart';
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

  testWidgets('the sidebar collapses to a clean icon rail', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(DocsApp(initialSlug: 'components/code-block', initialSettings: const DocsSettings()));
    await tester.pump(const Duration(milliseconds: 400));
    final brand = find.text('Rubber UI');
    final lineHeight = tester.getSize(brand.first).height;

    tester.state<RubberSidebarLayoutState>(find.byType(RubberSidebarLayout)).toggle();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(RubberSidebar)).width, moreOrLessEquals(64, epsilon: 1));
    // The name keeps its one line (faded out), it is not squeezed into a column.
    expect(tester.getSize(brand.first).height, lineHeight);
    // Component pages have no icon: in the rail they fold away and the
    // Components page holds the highlight.
    final owner = tester.widget<RubberIndicator>(find.byType(RubberIndicator).first).active;
    expect((owner! as State).widget, isA<RubberSidebarItem>().having((w) => w.label, 'label', 'Components'));

    tester.state<RubberSidebarLayoutState>(find.byType(RubberSidebarLayout)).toggle();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });

  group('phone', () {
    for (final slug in ['introduction', 'theming', 'components', 'components/data-table', 'components/sidebar']) {
      testWidgets(slug, (tester) => open(tester, pageForSlug(slug)!, const Size(390, 844), dark: true));
    }
  });
}
