import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/main.dart';

void main() {
  testWidgets('switching language rebuilds page content', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(find.text('العب'), findsWidgets);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('Play'), findsWidgets,
        reason: 'nav label must rebuild in the new language after the switch');
    expect(find.text('العب'), findsNothing);
  });
}
