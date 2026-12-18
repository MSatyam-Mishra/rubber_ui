import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slime_ui/src/components/bottom_nav_bar.dart';
import 'package:slime_ui/src/foundation/slime_app.dart';
import 'package:slime_ui/src/foundation/slime_body.dart';
import 'package:slime_ui/src/foundation/slime_icons.dart';
import 'package:slime_ui/src/foundation/slime_indicator.dart';
import 'package:slime_ui/src/foundation/slime_theme.dart';

Widget app(Widget child, {double bottomInset = 0, double width = 400}) => SlimeApp(
      theme: SlimeThemeData.light(alive: false),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(padding: EdgeInsets.only(bottom: bottomInset)),
          child: Align(alignment: Alignment.bottomCenter, child: SizedBox(width: width, child: child)),
        ),
      ),
    );

Future<void> frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

const _items = [
  SlimeBottomNavItem(value: 'home', icon: SlimeIcon(SlimeIcons.home), label: 'Home'),
  SlimeBottomNavItem(value: 'search', icon: SlimeIcon(SlimeIcons.search), label: 'Search'),
  SlimeBottomNavItem(value: 'inbox', icon: SlimeIcon(SlimeIcons.inbox), label: 'Inbox'),
  SlimeBottomNavItem(value: 'me', icon: SlimeIcon(SlimeIcons.user), label: 'Profile'),
];

/// A bar whose selection is kept in local state, logging every callback.
class _Harness extends StatefulWidget {
  const _Harness({
    this.items = _items,
    this.labels = SlimeBottomNavLabels.always,
    this.style = SlimeBottomNavStyle.floating,
    this.enabled = true,
    this.action,
    required this.log,
  });

  final List<SlimeBottomNavItem<String>> items;
  final SlimeBottomNavLabels labels;
  final SlimeBottomNavStyle style;
  final bool enabled;
  final Widget? action;
  final List<String> log;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  String _value = 'home';

  @override
  Widget build(BuildContext context) {
    return SlimeBottomNavBar<String>(
      items: widget.items,
      value: _value,
      labels: widget.labels,
      style: widget.style,
      action: widget.action,
      onChanged: widget.enabled
          ? (v) {
              widget.log.add('change:$v');
              setState(() => _value = v);
            }
          : null,
      onReselect: (v) => widget.log.add('reselect:$v'),
    );
  }
}

/// The rect of the selection blob drawn by the bar's indicator.
Rect blobRect(WidgetTester tester) {
  final indicator = find.byType(SlimeIndicator).first;
  final layout = find.descendant(of: indicator, matching: find.byType(CustomSingleChildLayout)).first;
  return tester.getRect(find.descendant(of: layout, matching: find.byType(SlimeBody)).first);
}

void main() {
  testWidgets('renders every destination with its label', (tester) async {
    await tester.pumpWidget(app(_Harness(log: [])));
    await frames(tester);
    for (final label in ['Home', 'Search', 'Inbox', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a destination selects it and the blob follows', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(app(_Harness(log: log)));
    await frames(tester);
    final before = blobRect(tester);

    await tester.tap(find.text('Inbox'));
    await frames(tester, 30);
    expect(log, ['change:inbox']);

    final after = blobRect(tester);
    final icon = tester.getCenter(find.byWidgetPredicate((w) => w is SlimeIcon && w.icon == SlimeIcons.inbox));
    expect(after.center.dx, closeTo(icon.dx, 1.5));
    expect(after.center.dx, greaterThan(before.center.dx + 100));
  });

  testWidgets('tapping the selected destination reselects instead', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(app(_Harness(log: log)));
    await frames(tester);
    await tester.tap(find.text('Home'));
    await frames(tester);
    expect(log, ['reselect:home']);
  });

  testWidgets('a null onChanged disables the bar, and disabled items ignore taps', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(app(_Harness(log: log, enabled: false)));
    await frames(tester);
    await tester.tap(find.text('Search'));
    await frames(tester);
    expect(log, isEmpty);

    await tester.pumpWidget(app(_Harness(
      log: log,
      items: [
        ..._items.take(3),
        const SlimeBottomNavItem(value: 'me', icon: SlimeIcon(SlimeIcons.user), label: 'Profile', enabled: false),
      ],
    )));
    await frames(tester);
    await tester.tap(find.text('Profile'));
    await frames(tester);
    expect(log, isEmpty);
    await tester.tap(find.text('Search'));
    await frames(tester);
    expect(log, ['change:search']);
  });

  testWidgets('labels: selected shows only the picked label, never shows none', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(app(_Harness(log: log, labels: SlimeBottomNavLabels.selected)));
    await frames(tester);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Search'), findsNothing);

    await tester.tap(find.byWidgetPredicate((w) => w is SlimeIcon && w.icon == SlimeIcons.search));
    await frames(tester, 30);
    expect(log, ['change:search']);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await tester.pumpWidget(app(_Harness(log: log, labels: SlimeBottomNavLabels.never)));
    await frames(tester);
    for (final label in ['Home', 'Search', 'Inbox', 'Profile']) {
      expect(find.text(label), findsNothing);
    }
  });

  testWidgets('screen readers get a selected button per destination', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app(_Harness(log: [], labels: SlimeBottomNavLabels.never)));
    await frames(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Home')),
      isSemantics(label: 'Home', isButton: true, hasSelectedState: true, isSelected: true, isInMutuallyExclusiveGroup: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Inbox')),
      isSemantics(label: 'Inbox', isButton: true, hasSelectedState: true, isSelected: false),
    );
    handle.dispose();
  });

  testWidgets('arrow keys move focus between items and Enter opens one', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(app(_Harness(log: log)));
    await frames(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await frames(tester, 4);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await frames(tester, 4);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await frames(tester);
    expect(log, ['change:inbox']);

    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await frames(tester);
    expect(log, ['change:inbox', 'change:me']);
  });

  testWidgets('the center action sits between the two halves and is pressable', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(app(_Harness(
      log: [],
      action: SlimeBottomNavAction(
        icon: const SlimeIcon(SlimeIcons.plus),
        semanticLabel: 'New post',
        onPressed: () => pressed++,
      ),
    )));
    await frames(tester);

    final action = tester.getRect(find.byType(SlimeBottomNavAction));
    final bar = tester.getRect(find.byType(SlimeBottomNavBar<String>));
    final search = tester.getCenter(find.text('Search'));
    final inbox = tester.getCenter(find.text('Inbox'));
    expect(action.center.dx, closeTo(bar.center.dx, 1));
    expect(search.dx, lessThan(action.left));
    expect(inbox.dx, greaterThan(action.right));

    await tester.tap(find.byType(SlimeBottomNavAction));
    await frames(tester);
    expect(pressed, 1);
  });

  testWidgets('floating adds the bottom inset as margin; docked pads inside and trims its corners', (tester) async {
    await tester.pumpWidget(app(_Harness(log: []), bottomInset: 20));
    await frames(tester);
    final floating = tester.getRect(find.byType(SlimeBottomNavBar<String>));
    final floatingBody = tester.getRect(find.byType(SlimeBody).first);
    expect(floating.bottom - floatingBody.bottom, closeTo(12 + 20, 0.5));
    expect(floatingBody.left - floating.left, closeTo(14, 0.5));

    await tester.pumpWidget(app(_Harness(log: [], style: SlimeBottomNavStyle.docked), bottomInset: 20));
    await frames(tester);
    final docked = tester.getRect(find.byType(SlimeBottomNavBar<String>));
    final dockedBody = tester.getRect(find.byType(SlimeBody).first);
    expect(dockedBody.width, closeTo(docked.width, 0.5));
    // The body hangs below the bar (its rounded bottom is cut off)...
    expect(dockedBody.bottom, greaterThan(docked.bottom + 10));
    // ...but the destinations stay clear of the inset.
    expect(tester.getRect(find.text('Home')).bottom, lessThan(docked.bottom - 20));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the blob sits one even gap from the top and both ends', (tester) async {
    final plus = SlimeBottomNavAction(icon: const SlimeIcon(SlimeIcons.plus), semanticLabel: 'New', onPressed: () {});
    final cases = <(SlimeBottomNavStyle, Widget?, double)>[
      (SlimeBottomNavStyle.floating, null, 400),
      (SlimeBottomNavStyle.docked, null, 400),
      // A phone-sized docked bar with a center action leaves the cells tight.
      (SlimeBottomNavStyle.docked, plus, 328),
    ];
    for (final (style, action, width) in cases) {
      await tester.pumpWidget(app(_Harness(log: [], style: style, action: action), width: width));
      await frames(tester, 30);
      final body = tester.getRect(find.byType(SlimeBody).first);
      var blob = blobRect(tester);
      expect(blob.top - body.top, closeTo(8, 0.5), reason: '$style top');
      expect(blob.left - body.left, closeTo(8, 0.5), reason: '$style left');

      await tester.tap(find.text('Profile'));
      await frames(tester, 30);
      blob = blobRect(tester);
      expect(body.right - blob.right, closeTo(8, 0.5), reason: '$style right');
      expect(blob.top - body.top, closeTo(8, 0.5), reason: '$style top after moving');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a floating bar stops growing on wide screens and centers', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(_Harness(log: []), width: 1100));
    await frames(tester);
    final body = tester.getRect(find.byType(SlimeBody).first);
    expect(body.width, closeTo(4 * 104, 0.5));
    expect(body.center.dx, closeTo(tester.getRect(find.byType(SlimeBottomNavBar<String>)).center.dx, 0.5));
    final blob = blobRect(tester);
    expect(blob.left - body.left, closeTo(8, 0.5));
  });
}