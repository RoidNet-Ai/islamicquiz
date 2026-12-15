import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';

import 'support/taps.dart';

void main() {
  testWidgets('mistakes are collected and can be reviewed', (tester) async {
    final qs = allQuestions.take(3).toList();
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuizSession(s: S('ar'), qs: qs, onDone: (_, _) {}),
          ),
        ),
      ),
    );

    // Q1: wrong answer on purpose.
    final wrong1 = (qs[0].answer + 1) % 4;
    await tapVisible(tester, find.text(qs[0].options[wrong1]));
    await tapVisible(tester, find.text(S('ar').t('next')));

    // Q2 and Q3: correct answers.
    await tapVisible(tester, find.text(qs[1].options[qs[1].answer]));
    await tapVisible(tester, find.text(S('ar').t('next')));
    await tapVisible(tester, find.text(qs[2].options[qs[2].answer]));
    await tapVisible(tester, find.text(S('ar').t('next')));

    // Finish screen shows 2/3 and one mistake with a review button.
    expect(find.text('${S('ar').t('finish')}: 2 من 3'), findsOneWidget);
    // The count is in the button, not on a line of its own.
    expect(find.text('${S('ar').t('mistakes_count')}: 1'), findsNothing);
    final review = S('ar').countLabel(1, 'review_mistakes');
    expect(find.text(review), findsOneWidget);

    // Review replays only the missed question.
    await tapVisible(tester, find.text(review));
    expect(find.text(qs[0].q), findsOneWidget);
    expect(find.textContaining("1 من 1"), findsOneWidget);

    // Answer it correctly this time; review ends with no mistakes left.
    await tapVisible(tester, find.text(qs[0].options[qs[0].answer]));
    await tapVisible(tester, find.text(S('ar').t('next')));
    expect(find.text('${S('ar').t('finish')}: 1 من 1'), findsOneWidget);
    expect(find.text(S('ar').countLabel(1, 'review_mistakes')), findsNothing);
  });
}
