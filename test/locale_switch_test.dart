import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/main.dart';

void main() {
  testWidgets('switching language rebuilds page content', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(find.text('ابدأ جولة'), findsWidgets);

    await tester.tap(find.text('الإنجليزية'));
    await tester.pumpAndSettle();

    expect(
      find.text('Start a round'),
      findsWidgets,
      reason: 'home CTA must rebuild in the new language after the switch',
    );
    expect(find.text('ابدأ جولة'), findsNothing);
  });
}
