import 'package:flutter_test/flutter_test.dart';
import 'package:slime_ui_example/main.dart';

void main() {
  testWidgets('showcase builds', (tester) async {
    await tester.pumpWidget(const ShowcaseApp());
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Slime UI'), findsOneWidget);
    expect(find.text('Is it accessible?'), findsOneWidget);
  });
}
