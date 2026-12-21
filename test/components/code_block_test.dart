import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubber_ui/rubber_ui.dart';

Widget _app(Widget child, {RubberThemeData? theme}) => RubberApp(
  theme: theme ?? RubberThemeData.light(alive: false),
  home: SingleChildScrollView(
    child: Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SizedBox(width: 600, child: child),
      ),
    ),
  ),
);

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// The spans of the code text (the first rich text with more than one span).
List<TextSpan> _spans(WidgetTester tester) {
  final rich = tester
      .widgetList<RichText>(find.byType(RichText))
      .firstWhere(
        (t) =>
            t.text is TextSpan &&
            ((t.text as TextSpan).children?.length ?? 0) > 0,
      );
  final all = <TextSpan>[];
  (rich.text as TextSpan).visitChildren((span) {
    if (span is TextSpan && span.text != null) all.add(span);
    return true;
  });
  return all;
}

void main() {
  testWidgets('highlights Dart with the palette of the theme', (tester) async {
    final theme = RubberThemeData.light(alive: false);
    await tester.pumpWidget(
      _app(
        const RubberCodeBlock("final label = Text('Hi'); // greet"),
        theme: theme,
      ),
    );
    await _frames(tester);
    final palette = RubberCodePalette.of(theme, background: theme.surface.base);
    final spans = _spans(tester);
    Color? colorOf(String text) =>
        spans.firstWhere((s) => s.text!.contains(text)).style?.color;
    expect(colorOf('final'), palette.keyword);
    expect(colorOf('Text'), palette.type);
    expect(colorOf("'Hi'"), palette.string);
    expect(colorOf('// greet'), palette.comment);
  });

  testWidgets('copies the code and reports it', (tester) async {
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    var copied = 0;
    await tester.pumpWidget(
      _app(
        RubberCodeBlock(
          'flutter pub get\n\n',
          language: RubberCodeLanguage.shell,
          onCopied: () => copied++,
        ),
      ),
    );
    await _frames(tester);
    Finder icon(RubberIcons i) =>
        find.byWidgetPredicate((w) => w is RubberIcon && w.icon == i);
    await tester.tap(icon(RubberIcons.copy));
    await _frames(tester);
    expect(clipboard, 'flutter pub get');
    expect(copied, 1);
    expect(icon(RubberIcons.check), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a title adds a header with the language', (tester) async {
    await tester.pumpWidget(
      _app(
        const RubberCodeBlock(
          'name: demo',
          language: RubberCodeLanguage.yaml,
          title: 'pubspec.yaml',
        ),
      ),
    );
    await _frames(tester);
    expect(find.text('pubspec.yaml'), findsOneWidget);
    expect(find.text('yaml'), findsOneWidget);
  });

  testWidgets('numbers lines, and folds long code until asked', (tester) async {
    final code = [for (var i = 0; i < 30; i++) 'final v$i = $i;'].join('\n');
    await tester.pumpWidget(
      _app(
        RubberCodeBlock(
          code,
          lineNumbers: true,
          collapsedLines: 10,
          highlightedLines: const {2},
        ),
      ),
    );
    await _frames(tester);
    expect(
      find.text([for (var n = 1; n <= 30; n++) '$n'].join('\n')),
      findsOneWidget,
    );
    final folded = tester.getSize(find.byType(RubberCodeBlock)).height;
    await tester.tap(find.text('Show all 30 lines'));
    await _frames(tester);
    expect(find.text('Show less'), findsOneWidget);
    expect(
      tester.getSize(find.byType(RubberCodeBlock)).height,
      greaterThan(folded + 200),
    );
  });

  test('every scheme gives readable code colors that follow its hues', () {
    final keywords = <Color>{};
    for (final scheme in RubberScheme.values) {
      for (final t in [
        RubberThemeData.light(scheme: scheme),
        RubberThemeData.dark(scheme: scheme),
      ]) {
        final back = t.surface.base;
        final p = RubberCodePalette.of(t, background: back);
        final name = '${scheme.label} ${t.brightness.name}';
        for (final (label, color) in [
          ('plain', p.plain),
          ('keyword', p.keyword),
          ('type', p.type),
          ('string', p.string),
          ('number', p.number),
          ('annotation', p.annotation),
        ]) {
          expect(
            _contrast(color, back),
            greaterThan(4.4),
            reason: '$name $label',
          );
        }
        expect(
          _contrast(p.comment, back),
          greaterThan(3.9),
          reason: '$name comment',
        );
        if (t.brightness == Brightness.light) keywords.add(p.keyword);
      }
    }
    // Keywords re-color with the scheme.
    expect(keywords.length, greaterThan(20));
  });

  test('JSON keys, strings and literals get their own colors', () {
    final p = RubberCodePalette.of(RubberThemeData.dark());
    final spans = p.highlight(
      '{"on": true, "name": "x", "n": 2}',
      RubberCodeLanguage.json,
    );
    Color? colorOf(String text) =>
        spans.firstWhere((s) => s.text!.contains(text)).style?.color;
    expect(colorOf('"on"'), p.keyword);
    expect(colorOf('"x"'), p.string);
    expect(colorOf('true'), p.type);
    expect(colorOf('2'), p.number);
  });
}
