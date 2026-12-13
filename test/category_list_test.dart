// Each category row says how many questions it holds, in Arabic-Indic digits.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('every category row shows its own question count', (t) async {
    final s = S('ar');
    await t.pumpWidget(
      MaterialApp(
        theme: quizTheme(arabic: true),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: PlayPage(s: s)),
        ),
      ),
    );
    await t.pumpAndSettle();
    var checked = 0;
    for (final cat in cats) {
      final count = byCat(cat).length;
      if (count < 10) continue;
      expect(
        find.text('${s.digits(count)} ${s.t('questions_count')}'),
        findsOneWidget,
        reason: '$cat should show $count',
      );
      checked++;
    }
    // A loop that finds nothing to check would pass over an empty subject.
    expect(checked, greaterThanOrEqualTo(3), reason: 'checked $checked rows');
  });
}
