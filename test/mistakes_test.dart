import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';

// The question screen scrolls, and a tap on a widget below the fold only
// warns: the tap misses and the test carries on as if it landed. So every tap
// here scrolls its target into view first.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  final target = finder.first;
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
}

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
    expect(find.text('${S('ar').t('finish')}: ٢ من ٣'), findsOneWidget);
    expect(find.text('${S('ar').t('mistakes_count')}: ١'), findsOneWidget);
    expect(find.text(S('ar').t('review_mistakes')), findsWidgets);

    // Review replays only the missed question.
    await tapVisible(tester, find.text(S('ar').t('review_mistakes')));
    expect(find.text(qs[0].q), findsOneWidget);
    expect(find.textContaining("١ من ١"), findsOneWidget);

    // Answer it correctly this time; review ends with no mistakes left.
    await tapVisible(tester, find.text(qs[0].options[qs[0].answer]));
    await tapVisible(tester, find.text(S('ar').t('next')));
    expect(find.text('${S('ar').t('finish')}: ١ من ١'), findsOneWidget);
    expect(find.text('${S('ar').t('mistakes_count')}: ١'), findsNothing);
  });
}
