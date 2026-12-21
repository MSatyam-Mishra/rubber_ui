import 'dart:ui' show SemanticsRole;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/src/components/breadcrumb.dart';
import 'package:rubber_ui/src/components/button.dart';
import 'package:rubber_ui/src/components/button_group.dart';
import 'package:rubber_ui/src/components/checkbox.dart';
import 'package:rubber_ui/src/components/field.dart';
import 'package:rubber_ui/src/components/form.dart';
import 'package:rubber_ui/src/components/input.dart';
import 'package:rubber_ui/src/components/pagination.dart';
import 'package:rubber_ui/src/components/resizable.dart';
import 'package:rubber_ui/src/components/scroll_area.dart';
import 'package:rubber_ui/src/components/tabs.dart';
import 'package:rubber_ui/src/foundation/rubber_app.dart';
import 'package:rubber_ui/src/foundation/rubber_body.dart';
import 'package:rubber_ui/src/foundation/rubber_icons.dart';
import 'package:rubber_ui/src/foundation/rubber_indicator.dart';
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

/// Horizontal translation of the shake transform of the [RubberField] that
/// contains [text].
double shakeOffset(WidgetTester tester, String text) {
  final field = find
      .ancestor(of: find.text(text), matching: find.byType(RubberField))
      .first;
  final transform = tester.widget<Transform>(
    find.descendant(of: field, matching: find.byType(Transform)).first,
  );
  return transform.transform.getTranslation().x;
}

void main() {
  group('RubberField', () {
    testWidgets('shows label and description, drops in the error and shakes', (
      tester,
    ) async {
      String? error;
      late StateSetter set;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 320,
            child: StatefulBuilder(
              builder: (context, setState) {
                set = setState;
                return RubberField(
                  label: const Text('Email'),
                  description: const Text('We never share it.'),
                  error: error,
                  focusNode: focus,
                  child: RubberInput(focusNode: focus),
                );
              },
            ),
          ),
        ),
      );
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('We never share it.'), findsOneWidget);
      expect(shakeOffset(tester, 'Email'), 0);

      await tester.tap(find.text('Email'));
      await tester.pump();
      expect(
        focus.hasFocus,
        isTrue,
        reason: 'tapping the label focuses the control',
      );

      set(() => error = 'Enter a valid email.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(find.text('Enter a valid email.'), findsOneWidget);
      var moved = 0.0;
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        moved = moved > shakeOffset(tester, 'Email').abs()
            ? moved
            : shakeOffset(tester, 'Email').abs();
      }
      expect(
        moved,
        greaterThan(1),
        reason: 'the field shakes when the error appears',
      );
      expect(
        focus.hasFocus,
        isTrue,
        reason: 'the shake keeps the control state',
      );
      await frames(tester);
      expect(shakeOffset(tester, 'Email'), 0);

      set(() => error = null);
      await frames(tester);
      expect(find.text('Enter a valid email.'), findsNothing);
    });

    testWidgets('horizontal field, field set and group lay out', (
      tester,
    ) async {
      var checked = false;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 400,
            child: StatefulBuilder(
              builder: (context, setState) => RubberFieldSet(
                legend: const Text('Notifications'),
                description: const Text('Pick what we send you.'),
                children: [
                  RubberField(
                    orientation: RubberFieldOrientation.horizontal,
                    label: const Text('Weekly digest'),
                    onLabelTap: () => setState(() => checked = !checked),
                    child: RubberCheckbox(
                      value: checked,
                      onChanged: (v) => setState(() => checked = v ?? false),
                    ),
                  ),
                  const RubberField(
                    orientation: RubberFieldOrientation.horizontal,
                    trailingControl: true,
                    labelWidth: 100,
                    label: Text('Name'),
                    child: RubberInput(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Notifications'), findsOneWidget);
      await tester.tap(find.text('Weekly digest'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(checked, isTrue);
      expect(
        tester.getTopLeft(find.text('Name')).dx,
        lessThan(tester.getTopLeft(find.byType(RubberInput)).dx),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('RubberForm', () {
    testWidgets('failed submit shows errors and shakes, valid submit saves', (
      tester,
    ) async {
      final key = GlobalKey<RubberFormState>();
      var submitted = 0;
      String? savedName;
      bool? savedTerms;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 360,
            child: RubberForm(
              key: key,
              onSubmit: () => submitted++,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RubberTextFormField(
                    label: const Text('Username'),
                    validator: (v) =>
                        (v ?? '').length < 2 ? 'Too short.' : null,
                    onSaved: (v) => savedName = v,
                  ),
                  RubberFormField<bool>(
                    initialValue: false,
                    validator: (v) => v == true ? null : 'Accept the terms.',
                    onSaved: (v) => savedTerms = v,
                    builder: (field) => RubberCheckbox(
                      value: field.value ?? false,
                      invalid: field.hasError,
                      label: const Text('Terms'),
                      onChanged: field.didChange,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(key.currentState!.submit(), isFalse);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Too short.'), findsOneWidget);
      expect(find.text('Accept the terms.'), findsOneWidget);
      expect(submitted, 0);
      expect(
        shakeOffset(tester, 'Username').abs() +
            shakeOffset(tester, 'Terms').abs(),
        greaterThan(0.5),
      );
      await frames(tester);

      // Same errors again: the fields still shake.
      key.currentState!.submit();
      await tester.pump();
      var moved = 0.0;
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        moved = moved > shakeOffset(tester, 'Username').abs()
            ? moved
            : shakeOffset(tester, 'Username').abs();
      }
      expect(moved, greaterThan(1));
      await frames(tester);

      await tester.enterText(find.byType(EditableText), 'duck');
      await tester.tap(find.text('Terms'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(key.currentState!.submit(), isTrue);
      await frames(tester);
      expect(submitted, 1);
      expect(savedName, 'duck');
      expect(savedTerms, isTrue);
      expect(find.text('Too short.'), findsNothing);

      key.currentState!.reset();
      await frames(tester);
      expect(find.text('duck'), findsNothing);
    });

    testWidgets('autovalidate on user interaction and RubberForm.of', (
      tester,
    ) async {
      var submitted = false;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 360,
            child: RubberForm(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onSubmit: () => submitted = true,
              child: Builder(
                builder: (context) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RubberTextFormField(
                      initialValue: 'ok',
                      validator: (v) =>
                          (v ?? '').contains('@') ? null : 'Needs an @.',
                    ),
                    RubberButton(
                      onPressed: () => RubberForm.of(context).submit(),
                      child: const Text('Send'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Needs an @.'), findsNothing);
      await tester.enterText(find.byType(EditableText), 'nope');
      await frames(tester, 4);
      expect(find.text('Needs an @.'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'a@b');
      await frames(tester, 4);
      expect(find.text('Needs an @.'), findsNothing);
      await tester.tap(find.text('Send'));
      await frames(tester);
      expect(submitted, isTrue);
    });
  });

  group('RubberTabs', () {
    List<RubberTabsItem<String>> items() => const [
      RubberTabsItem(
        value: 'account',
        label: Text('Account'),
        content: Text('Account content'),
      ),
      RubberTabsItem(
        value: 'password',
        label: Text('Password'),
        content: Text('Password content'),
      ),
      RubberTabsItem(
        value: 'billing',
        label: Text('Billing'),
        enabled: false,
        content: Text('Billing content'),
      ),
      RubberTabsItem(
        value: 'team',
        label: Text('Team'),
        content: Text('Team content'),
      ),
    ];

    testWidgets('tap switches content, disabled tabs do nothing', (
      tester,
    ) async {
      final changes = <String>[];
      await tester.pumpWidget(
        app(RubberTabs<String>(items: items(), onChanged: changes.add)),
      );
      await tester.pump();
      expect(find.text('Account content'), findsOneWidget);
      await tester.tap(find.text('Password'));
      await frames(tester);
      expect(find.text('Password content'), findsOneWidget);
      expect(find.text('Account content'), findsNothing);
      expect(changes, ['password']);
      await tester.tap(find.text('Billing'));
      await frames(tester);
      expect(find.text('Password content'), findsOneWidget);
      expect(changes, ['password']);

      // The blob sits on the active tab.
      final blob = find
          .descendant(
            of: find.byType(RubberIndicator),
            matching: find.byType(RubberBody),
          )
          .last;
      final tab = find.ancestor(
        of: find.text('Password'),
        matching: find.byType(RubberIndicatorTarget),
      );
      expect(
        tester.getRect(blob).center.dx,
        moreOrLessEquals(tester.getRect(tab).center.dx, epsilon: 1),
      );
    });

    testWidgets('arrow keys, Home and End move between enabled tabs', (
      tester,
    ) async {
      String? value = 'account';
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberTabs<String>(
              items: items(),
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await frames(tester, 4);
      expect(value, 'password');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await frames(tester, 4);
      expect(value, 'team', reason: 'skips the disabled tab');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await frames(tester, 4);
      expect(value, 'account', reason: 'wraps around');
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await frames(tester, 4);
      expect(value, 'team');
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await frames(tester, 4);
      expect(value, 'account');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await frames(tester, 4);
      expect(value, 'team');
      expect(find.text('Team content'), findsOneWidget);
    });

    testWidgets('line variant and semantics', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          RubberTabs<int>(
            variant: RubberTabsVariant.line,
            initialValue: 2,
            items: const [
              RubberTabsItem(value: 1, label: Text('One')),
              RubberTabsItem(value: 2, label: Text('Two')),
            ],
          ),
        ),
      );
      await frames(tester, 4);
      expect(
        tester.getSemantics(find.text('Two')),
        isSemantics(
          role: SemanticsRole.tab,
          isSelected: true,
          label: 'Two',
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('One')),
        isSemantics(role: SemanticsRole.tab, isSelected: false, label: 'One'),
      );
      await tester.tap(find.text('One'));
      await frames(tester);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  });

  group('RubberScrollArea', () {
    testWidgets('shows the thumb while scrolling and drags it', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 240,
            height: 200,
            child: RubberScrollArea(
              controller: controller,
              child: Column(
                children: [
                  for (var i = 0; i < 40; i++)
                    SizedBox(height: 30, child: Text('Tag $i')),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final fade = find.descendant(
        of: find.byType(RubberScrollArea),
        matching: find.byType(FadeTransition),
      );
      expect(fade, findsOneWidget);
      expect(tester.widget<FadeTransition>(fade).opacity.value, 0);

      controller.jumpTo(300);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester.widget<FadeTransition>(fade).opacity.value,
        greaterThan(0.9),
      );

      // Drag the thumb down: the content follows.
      final thumb = find
          .descendant(of: fade, matching: find.byType(RubberBody))
          .last;
      final before = controller.offset;
      await tester.drag(thumb, const Offset(0, 40));
      await frames(tester);
      expect(controller.offset, greaterThan(before + 100));

      // Dragging far past the end clamps the content.
      await tester.drag(thumb, const Offset(0, 400));
      await frames(tester);
      expect(controller.offset, controller.position.maxScrollExtent);

      // Fades out when idle.
      await frames(tester, 40);
      expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
    });

    testWidgets('builder mode, horizontal, mouse wheel', (tester) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            height: 120,
            child: RubberScrollArea.builder(
              scrollDirection: Axis.horizontal,
              builder: (context, controller) => ListView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: 30,
                itemBuilder: (context, i) =>
                    SizedBox(width: 80, child: Text('Art $i')),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      pointer.hover(tester.getCenter(find.byType(ListView)));
      await tester.sendEventToBinding(pointer.scroll(const Offset(200, 0)));
      await frames(tester);
      final list = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(list.position.pixels, greaterThan(0));
      // Scroll back past the start: the thumb squashes, nothing breaks.
      await tester.sendEventToBinding(pointer.scroll(const Offset(-2000, 0)));
      await frames(tester);
      expect(list.position.pixels, 0);
      await tester.sendEventToBinding(pointer.scroll(const Offset(-100, 0)));
      await frames(tester, 30);
      expect(tester.takeException(), isNull);
    });
  });

  group('RubberResizable', () {
    Widget group({
      ValueChanged<List<double>>? onLayout,
      Axis direction = Axis.horizontal,
    }) => SizedBox(
      width: 414,
      height: 300,
      child: RubberResizablePanelGroup(
        direction: direction,
        onLayout: onLayout,
        children: const [
          RubberResizablePanel(
            defaultSize: 0.5,
            minSize: 0.25,
            child: Text('Left'),
          ),
          RubberResizableHandle(withHandle: true),
          RubberResizablePanel(
            defaultSize: 0.5,
            minSize: 0.2,
            child: Text('Right'),
          ),
        ],
      ),
    );

    double leftWidth(WidgetTester tester) => tester
        .getSize(
          find
              .ancestor(of: find.text('Left'), matching: find.byType(ClipRect))
              .first,
        )
        .width;

    testWidgets('drags, resists past the limit and springs back', (
      tester,
    ) async {
      List<double>? layout;
      await tester.pumpWidget(app(group(onLayout: (v) => layout = v)));
      await tester.pump();
      expect(leftWidth(tester), moreOrLessEquals(200, epsilon: 0.5));

      final handle = find.byType(RubberResizableHandle);
      await tester.drag(handle, const Offset(60, 0));
      await frames(tester);
      expect(leftWidth(tester), moreOrLessEquals(260, epsilon: 1));
      expect(layout![0], moreOrLessEquals(0.65, epsilon: 0.01));

      // Drag way past the minimum: rubber band, then back to the limit.
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await gesture.moveBy(const Offset(-20, 0));
      await gesture.moveBy(const Offset(-260, 0));
      await tester.pump();
      final stretched = leftWidth(tester);
      expect(stretched, lessThan(100), reason: 'went past the 25% limit');
      expect(
        stretched,
        greaterThan(400 * 0.25 - 400 * 0.13),
        reason: 'but resisted',
      );
      await gesture.up();
      await frames(tester, 30);
      expect(leftWidth(tester), moreOrLessEquals(100, epsilon: 0.5));
      expect(layout![0], moreOrLessEquals(0.25, epsilon: 0.001));
    });

    testWidgets('keyboard arrows move a focused handle', (tester) async {
      await tester.pumpWidget(app(group()));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await frames(tester, 30);
      expect(leftWidth(tester), moreOrLessEquals(220, epsilon: 0.5));
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await frames(tester, 30);
      expect(leftWidth(tester), moreOrLessEquals(320, epsilon: 0.5));
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await frames(tester, 30);
      expect(leftWidth(tester), moreOrLessEquals(100, epsilon: 0.5));
    });

    testWidgets('nested vertical group', (tester) async {
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 414,
            height: 300,
            child: RubberResizablePanelGroup(
              children: [
                RubberResizablePanel(child: Text('One')),
                RubberResizableHandle(),
                RubberResizablePanel(
                  child: RubberResizablePanelGroup(
                    direction: Axis.vertical,
                    children: [
                      RubberResizablePanel(
                        defaultSize: 0.25,
                        child: Text('Two'),
                      ),
                      RubberResizableHandle(),
                      RubberResizablePanel(
                        defaultSize: 0.75,
                        child: Text('Three'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      final top = tester.getSize(
        find
            .ancestor(of: find.text('Two'), matching: find.byType(ClipRect))
            .first,
      );
      expect(top.width, moreOrLessEquals(200, epsilon: 0.5));
      expect(top.height, moreOrLessEquals(71.5, epsilon: 0.5));
      final inner = find.byType(RubberResizableHandle).last;
      await tester.drag(inner, const Offset(0, 50));
      await frames(tester);
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('Two'),
                    matching: find.byType(ClipRect),
                  )
                  .first,
            )
            .height,
        moreOrLessEquals(121.5, epsilon: 1),
      );
    });
  });

  group('RubberButtonGroup', () {
    testWidgets('fuses segments into one bar and presses them', (tester) async {
      final pressed = <String>[];
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 600,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RubberButtonGroup(
                  children: [
                    RubberButtonGroup(
                      children: [
                        RubberButton(
                          variant: RubberButtonVariant.ghost,
                          onPressed: () => pressed.add('back'),
                          child: const Text('Back'),
                        ),
                      ],
                    ),
                    RubberButtonGroup(
                      children: [
                        RubberButton(
                          variant: RubberButtonVariant.ghost,
                          onPressed: () => pressed.add('archive'),
                          child: const Text('Archive'),
                        ),
                        RubberButton(
                          variant: RubberButtonVariant.ghost,
                          onPressed: () => pressed.add('report'),
                          child: const Text('Report'),
                        ),
                        const RubberButtonGroupText(child: Text('or')),
                        const RubberButton(
                          variant: RubberButtonVariant.ghost,
                          onPressed: null,
                          child: Text('Off'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 300,
                  child: RubberButtonGroup(
                    children: [
                      const RubberButtonGroupText(child: Text('https://')),
                      const Expanded(
                        child: RubberInput(placeholder: 'example.com'),
                      ),
                      RubberButton(
                        variant: RubberButtonVariant.ghost,
                        onPressed: () => pressed.add('go'),
                        child: const Text('Go'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                RubberButtonGroup(
                  orientation: Axis.vertical,
                  separators: false,
                  children: [
                    RubberButton(
                      variant: RubberButtonVariant.ghost,
                      onPressed: () => pressed.add('up'),
                      child: const Text('Up'),
                    ),
                    const RubberButtonGroupSeparator(),
                    RubberButton(
                      variant: RubberButtonVariant.ghost,
                      onPressed: () => pressed.add('down'),
                      child: const Text('Down long'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      for (final label in [
        'Back',
        'Archive',
        'Report',
        'Off',
        'Go',
        'Up',
        'Down long',
      ]) {
        await tester.tap(find.text(label));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await frames(tester);
      expect(pressed, ['back', 'archive', 'report', 'go', 'up', 'down']);

      // Two separate bars for the nested groups; segments of a bar share its height.
      final archive = tester.getRect(
        find.ancestor(
          of: find.text('Archive'),
          matching: find.byType(RubberButton),
        ),
      );
      final report = tester.getRect(
        find.ancestor(
          of: find.text('Report'),
          matching: find.byType(RubberButton),
        ),
      );
      expect(archive.height, report.height);
      expect(report.left, greaterThan(archive.right));
      // Vertical segments share the widest width.
      final up = tester.getRect(
        find.ancestor(of: find.text('Up'), matching: find.byType(RubberButton)),
      );
      final down = tester.getRect(
        find.ancestor(
          of: find.text('Down long'),
          matching: find.byType(RubberButton),
        ),
      );
      expect(up.width, down.width);
      expect(find.byType(RubberInput), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('RubberBreadcrumb', () {
    testWidgets('links work, the last item is the current page', (
      tester,
    ) async {
      final visited = <String>[];
      await tester.pumpWidget(
        app(
          RubberBreadcrumb(
            items: [
              RubberBreadcrumbItem(
                label: const Text('Home'),
                onPressed: () => visited.add('home'),
              ),
              RubberBreadcrumbItem(
                label: const Text('Components'),
                onPressed: () => visited.add('components'),
              ),
              RubberBreadcrumbItem(
                label: const Text('Breadcrumb'),
                onPressed: () => visited.add('current'),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Home'));
      await tester.tap(find.text('Components'));
      await tester.tap(find.text('Breadcrumb'));
      await frames(tester);
      expect(visited, ['home', 'components']);

      // Hovering a link wiggles its chevrons without errors.
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text('Components')));
      await tester.pump(const Duration(milliseconds: 100));
      await mouse.removePointer();
      await frames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('collapses the middle into an ellipsis popover', (
      tester,
    ) async {
      final visited = <String>[];
      RubberBreadcrumbItem item(String name) => RubberBreadcrumbItem(
        label: Text(name),
        onPressed: () => visited.add(name),
      );
      await tester.pumpWidget(
        app(
          RubberBreadcrumb(
            maxItems: 4,
            items: [
              item('Home'),
              item('Docs'),
              item('Guides'),
              item('Forms'),
              item('Fields'),
              item('Field'),
            ],
          ),
        ),
      );
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Docs'), findsNothing);
      expect(find.text('Guides'), findsNothing);
      expect(find.text('Forms'), findsNothing);
      expect(find.text('Fields'), findsOneWidget);
      expect(find.text('Field'), findsOneWidget);

      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is RubberIcon && w.icon == RubberIcons.moreHorizontal,
        ),
      );
      await tester.pump();
      await frames(tester);
      expect(find.text('Docs'), findsOneWidget);
      expect(find.text('Forms'), findsOneWidget);
      await tester.tap(find.text('Guides'));
      await frames(tester);
      expect(visited, ['Guides']);
      expect(find.text('Docs'), findsNothing, reason: 'the popover closes');
    });
  });

  group('RubberPagination', () {
    test('page items with ellipses', () {
      expect(RubberPagination.pageItems(page: 1, pageCount: 5), [
        1,
        2,
        3,
        4,
        5,
      ]);
      expect(RubberPagination.pageItems(page: 1, pageCount: 10), [
        1,
        2,
        3,
        4,
        5,
        null,
        10,
      ]);
      expect(RubberPagination.pageItems(page: 5, pageCount: 10), [
        1,
        null,
        4,
        5,
        6,
        null,
        10,
      ]);
      expect(RubberPagination.pageItems(page: 10, pageCount: 10), [
        1,
        null,
        6,
        7,
        8,
        9,
        10,
      ]);
      expect(RubberPagination.pageItems(page: 4, pageCount: 10), [
        1,
        2,
        3,
        4,
        5,
        null,
        10,
      ]);
      expect(
        RubberPagination.pageItems(
          page: 10,
          pageCount: 20,
          siblingCount: 2,
          boundaryCount: 2,
        ),
        [1, 2, null, 8, 9, 10, 11, 12, null, 19, 20],
      );
      expect(RubberPagination.pageItems(page: 1, pageCount: 1), [1]);
      expect(RubberPagination.pageItems(page: 2, pageCount: 2), [1, 2]);
      expect(RubberPagination.pageItems(page: 1, pageCount: 0), isEmpty);
      expect(
        RubberPagination.pageItems(
          page: 3,
          pageCount: 7,
          siblingCount: 0,
          boundaryCount: 0,
        ),
        [null, 3, null],
      );

      // Exhaustive sanity: the current page and both ends are always shown,
      // numbers ascend, and every gap (and only a gap) is an ellipsis.
      for (var count = 1; count <= 25; count++) {
        for (var page = 1; page <= count; page++) {
          for (var siblings = 0; siblings <= 2; siblings++) {
            for (var boundary = 1; boundary <= 2; boundary++) {
              final items = RubberPagination.pageItems(
                page: page,
                pageCount: count,
                siblingCount: siblings,
                boundaryCount: boundary,
              );
              final reason =
                  'page $page of $count, siblings $siblings, boundary $boundary: $items';
              expect(items, contains(page), reason: reason);
              expect(items.first, 1, reason: reason);
              expect(items.last, count, reason: reason);
              for (var i = 1; i < items.length; i++) {
                final a = items[i - 1], b = items[i];
                if (a != null && b != null) expect(b, a + 1, reason: reason);
                if (b == null) {
                  expect(a, isNotNull, reason: reason);
                  expect(
                    items[i + 1]! - a!,
                    greaterThan(2),
                    reason: 'an ellipsis hides at least two pages: $reason',
                  );
                }
              }
              expect(
                items.length,
                lessThanOrEqualTo(2 * boundary + 2 * siblings + 3),
                reason: reason,
              );
            }
          }
        }
      }
    });

    testWidgets('numbers, previous / next and the sliding blob', (
      tester,
    ) async {
      var page = 1;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 700,
            child: StatefulBuilder(
              builder: (context, setState) => RubberPagination(
                page: page,
                pageCount: 10,
                onChanged: (p) => setState(() => page = p),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Previous'));
      await tester.pump();
      expect(page, 1, reason: 'previous is disabled on the first page');
      await tester.tap(find.text('3'));
      await frames(tester);
      expect(page, 3);
      final blob = find
          .descendant(
            of: find.byType(RubberIndicator),
            matching: find.byType(RubberBody),
          )
          .last;
      expect(
        tester.getRect(blob).center.dx,
        moreOrLessEquals(tester.getCenter(find.text('3')).dx, epsilon: 1),
      );
      await tester.tap(find.text('Next'));
      await frames(tester);
      expect(page, 4);
      await tester.tap(find.text('10'));
      await frames(tester);
      expect(page, 10);
      await tester.tap(find.text('Next'));
      await frames(tester);
      expect(page, 10, reason: 'next is disabled on the last page');
      expect(find.text('6'), findsOneWidget);
      expect(find.text('2'), findsNothing);
    });

    testWidgets('keyboard activation and disabled state', (tester) async {
      var page = 2;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => RubberPagination(
              page: page,
              pageCount: 3,
              showPreviousNext: false,
              onChanged: (p) => setState(() => page = p),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(tester);
      expect(page, 1);

      await tester.pumpWidget(
        app(const RubberPagination(page: 2, pageCount: 3)),
      );
      await tester.tap(find.text('3'));
      await frames(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
