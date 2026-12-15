import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Arabic phone groups preserve the country-code prefix', (
    tester,
  ) async {
    const raw = '+963 933 025 098';
    final visual = S('ar').numberIdentifier(raw);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Text(visual, textDirection: TextDirection.ltr),
      ),
    );
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText),
    );
    final first = visual.indexOf('+');
    final last = visual.lastIndexOf('8');
    final prefix = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: first, extentOffset: first + 1),
        )
        .single;
    final suffix = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: last, extentOffset: last + 1),
        )
        .single;
    expect(prefix.left, lessThan(suffix.left));
    expect(S('en').numberIdentifier(raw), raw);
  });

  testWidgets('Arabic current and total render in reading order', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuizSession(
              s: S('ar'),
              qs: allQuestions.take(100).toList(),
              onDone: (_, _) {},
            ),
          ),
        ),
      ),
    );
    // The Arabic UI carries no language note: every question is Arabic, so a
    // line saying so would tell the reader nothing.
    const progress = 'السؤال: 1 من 100';
    expect(find.text('النتيجة: 0 من 100'), findsOneWidget);
    final finder = find.text(progress);
    expect(finder, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: finder, matching: find.byType(RichText)),
    );
    final current = progress.indexOf('1 من');
    final total = progress.indexOf('100');
    final currentBox = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: current, extentOffset: current + 1),
        )
        .single;
    final totalBox = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: total, extentOffset: total + 3),
        )
        .single;
    expect(currentBox.left, greaterThan(totalBox.right));
    expect(S('en').fraction(1, 100), '1/100');
  });
  testWidgets('live score and result render 3 before 12 in Arabic', (
    tester,
  ) async {
    for (final pair in [
      ('score', 'النتيجة: 3 من 12'),
      ('finish', 'النتيجة النهائية: 3 من 12'),
    ]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: RoundCount(
            strings: S('ar'),
            label: pair.$1,
            current: 3,
            total: 12,
            result: pair.$1 == 'finish',
          ),
        ),
      );
      final finder = find.text(pair.$2);
      expect(finder, findsOneWidget);
      final p = tester.renderObject<RenderParagraph>(
        find.descendant(of: finder, matching: find.byType(RichText)),
      );
      final i = pair.$2.indexOf('3');
      final j = pair.$2.indexOf('12');
      final a = p
          .getBoxesForSelection(
            TextSelection(baseOffset: i, extentOffset: i + 1),
          )
          .single;
      final b = p
          .getBoxesForSelection(
            TextSelection(baseOffset: j, extentOffset: j + 2),
          )
          .single;
      expect(a.left, greaterThan(b.right));
    }
  });
}
