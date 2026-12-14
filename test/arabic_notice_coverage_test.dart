// The app tells the reader that some questions are Arabic only. That claim is
// only true if the notice counts the bank rather than a hand-kept number, and
// if the question screen puts every item on the right side of the line.
//
// The counts here are recomputed from the bank. They are not read out of the
// notice string, so a stale or hardcoded number fails instead of passing.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/core/translations_en.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

Widget hosted(Widget child, {required bool rtl}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: quizTheme(arabic: rtl),
  home: Directionality(
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    child: Scaffold(body: child),
  ),
);

void main() {
  final rendered =
      allQuestions.where((q) => translationsEn.containsKey(q.id)).toList();
  final unrendered =
      allQuestions.where((q) => !translationsEn.containsKey(q.id)).toList();

  test('the rendered and Arabic-only sets together are the whole bank', () {
    expect(translationsEn.keys.every((id) => allQuestions.any((q) => q.id == id)),
        isTrue, reason: 'a rendering for an item that does not exist');
    expect(rendered.length, translationsEn.length);
    expect(rendered.length, 702);
    expect(allQuestions.length, 1136);
    expect(unrendered.length, 434);
    expect(rendered.length + unrendered.length, allQuestions.length);
    expect(unrendered.every((q) => q.cat == 'quran'), isTrue,
        reason: 'unrendered outside the Quran category: '
            '${unrendered.where((q) => q.cat != 'quran').map((q) => q.id).join(', ')}');
  });

  test('the Arabic-only items are the ones whose key is scripture', () {
    // Everything the bank does not render in English, and why: the four
    // first-word items and the item keyed to the verse opening Al-Ikhlas.
    expect(
      unrendered.where((q) => !q.id.startsWith('gen_')).map((q) => q.id).toSet(),
      {'qu3_m4', 'qu15_e1', 'qu16_h1', 'qu17_e1', 'qu8_e1'},
    );
    expect(
      unrendered.where((q) => q.id.startsWith('gen_')).length,
      429,
      reason: 'the generated items without a rendering',
    );
  });

  testWidgets('the notice is one tap from home and shows counted numbers', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'arabic_notice_seen': true});
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('language_button')));
    await tester.pumpAndSettle();
    // One tap from the home: the screen where the reader picks a category.
    await tapVisible(tester, find.text(S('en').t('hub_start')));
    await tester.pumpAndSettle();
    final line = '${unrendered.length} of ${allQuestions.length}';
    expect(
      find.textContaining(line),
      findsOneWidget,
      reason: 'the notice line must show $line, counted from the bank',
    );
    // The explanation leads with the same number, so the reader does no
    // arithmetic: what they tapped is what the dialog says.
    await tapVisible(tester, find.byKey(const Key('arabic_notice')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining(line),
      ),
      findsOneWidget,
      reason: 'the notice must lead with $line, the number they tapped',
    );
  });

  testWidgets('every Arabic-only item says so on its own screen',
      (tester) async {
    final s = S('en');
    // The five hand-written items plus a spread of generated ones, so the
    // check covers both kinds of unrendered item.
    final sample = <Q>[
      ...unrendered.where((q) => !q.id.startsWith('gen_')),
      ...unrendered.where((q) => q.id.startsWith('gen_')).take(5),
    ];
    expect(sample, hasLength(10));
    for (final q in sample) {
      await tester.pumpWidget(hosted(
        QuizSession(key: ValueKey(q.id), s: s, qs: [q], onDone: (_, _) {}),
        rtl: false,
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining(s.t('questions_in_arabic')), findsOneWidget,
          reason: '${q.id} must be marked Arabic only');
      expect(find.byKey(const Key('question_notice')), findsOneWidget,
          reason: '${q.id} must open the notice from its own line');
      expect(find.textContaining(s.t('questions_arabic_and_english')),
          findsNothing, reason: '${q.id} claims an English rendering');
      expect(find.byKey(const Key('question_notice')), findsOneWidget);
    }
  });

  testWidgets('a rendered item shows its English line', (tester) async {
    final s = S('en');
    final sample = <Q>[
      ...rendered.where((q) => q.cat == 'quran').take(3),
      ...rendered.where((q) => q.cat == 'fiqh').take(2),
    ];
    for (final q in sample) {
      final en = translationsEn[q.id]!;
      await tester.pumpWidget(hosted(
        QuizSession(key: ValueKey(q.id), s: s, qs: [q], onDone: (_, _) {}),
        rtl: false,
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining(s.t('questions_arabic_and_english')),
          findsOneWidget, reason: '${q.id} must be marked as rendered');
      expect(find.text(en.stem), findsOneWidget,
          reason: '${q.id} must show its English stem');
    }
  });

  testWidgets('the Arabic UI carries no language note', (tester) async {
    final s = S('ar');
    final sample = <Q>[
      unrendered.first,
      rendered.firstWhere((q) => q.cat == 'quran'),
    ];
    for (final q in sample) {
      await tester.pumpWidget(hosted(
        QuizSession(key: ValueKey(q.id), s: s, qs: [q], onDone: (_, _) {}),
        rtl: true,
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining(s.t('questions_in_arabic')), findsNothing,
          reason: '${q.id} carries a note the Arabic UI cannot use');
      expect(find.textContaining(s.t('questions_arabic_and_english')),
          findsNothing, reason: '${q.id} carries a note the Arabic UI cannot use');
      expect(find.byKey(const Key('question_notice')), findsNothing);
    }
  });
}
