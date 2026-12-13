// Every question ends with a tap on «التالي». On a short screen the button used
// to sit below the explanation, so the most-pressed control in the app was off
// screen. It is pinned now, and the explanation is reachable by scrolling.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';

Q get _longest =>
    allQuestions.reduce((a, b) => a.q.length >= b.q.length ? a : b);

Widget _route(Q q) => MaterialApp(
  theme: quizTheme(arabic: true),
  home: Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: Text(S('ar').t(q.cat))),
      body: SafeArea(
        child: QuizSession(s: S('ar'), qs: [q], onDone: (_, _) {}),
      ),
    ),
  ),
);

Future<void> _answerWrong(WidgetTester t, Q q) async {
  final wrong = find.text(q.options[(q.answer + 1) % 4]);
  await t.ensureVisible(wrong);
  await t.tap(wrong);
  await t.pumpAndSettle();
}

void main() {
  for (final size in [const Size(320, 568), const Size(1080, 2400)]) {
    testWidgets('next is on screen after an answer at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final q = _longest;
      await t.pumpWidget(_route(q));
      await t.pumpAndSettle();
      final s = S('ar');
      // Before an answer there is nothing to go on to.
      expect(find.text(s.t('next')), findsNothing);
      await _answerWrong(t, q);
      final next = find.text(s.t('next'));
      expect(next, findsOneWidget);
      final box = next.evaluate().first.renderObject! as RenderBox;
      final bottom = box.localToGlobal(Offset.zero).dy + box.size.height;
      expect(
        bottom,
        lessThanOrEqualTo(size.height),
        reason: 'next ends at $bottom of ${size.height}',
      );
      // And it works where it sits, without scrolling first.
      await t.tap(next);
      await t.pumpAndSettle();
    });
  }

  testWidgets('the explanation is reachable by scrolling on a short screen', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final q = _longest;
    await t.pumpWidget(_route(q));
    await t.pumpAndSettle();
    await _answerWrong(t, q);
    final label = find.text(S('ar').t('explanation'));
    expect(label, findsOneWidget);
    await t.scrollUntilVisible(
      label,
      80,
      scrollable: find.byType(Scrollable).first,
    );
    expect(label, findsOneWidget);
  });
}
