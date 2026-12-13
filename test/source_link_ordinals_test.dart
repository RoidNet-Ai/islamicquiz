// Two or more sources used to print «اقرأ المصدر ١», where a bare ١ reads as an
// alef after a word. Each link now says its position in words.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('multiple source links are named in order, not numbered', (
    t,
  ) async {
    final q = allQuestions.firstWhere((x) => x.sourceLinks.length == 4);
    await t.pumpWidget(
      MaterialApp(
        theme: quizTheme(arabic: true),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuizSession(s: S('ar'), qs: [q], onDone: (_, _) {}),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final wrong = find.text(q.options[(q.answer + 1) % 4]);
    await t.ensureVisible(wrong);
    await t.tap(wrong);
    await t.pumpAndSettle();
    final s = S('ar');
    for (var i = 1; i <= 4; i++) {
      expect(find.text(s.t('source_link_$i')), findsOneWidget, reason: '$i');
    }
    expect(find.textContaining('${s.t('read_source')} ١'), findsNothing);
  });
}
