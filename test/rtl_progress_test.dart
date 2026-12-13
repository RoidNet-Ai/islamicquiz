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
    final last = visual.lastIndexOf('٨');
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
    // The progress line carries the Arabic-only notice as a suffix, on the same
    // line so it costs no height on a short screen.
    const progress = 'السؤال: ١ من ١٠٠ · الأسئلة بالعربية';
    expect(find.text('النتيجة: ٠ من ١٠٠'), findsOneWidget);
    final finder = find.text(progress);
    expect(finder, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: finder, matching: find.byType(RichText)),
    );
    final current = progress.indexOf('١ من');
    final total = progress.indexOf('١٠٠');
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
  testWidgets('live score and result render ٣ before ١٢ in Arabic', (
    tester,
  ) async {
    for (final pair in [
      ('score', 'النتيجة: ٣ من ١٢'),
      ('finish', 'النتيجة النهائية: ٣ من ١٢'),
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
      final i = pair.$2.indexOf('٣');
      final j = pair.$2.indexOf('١٢');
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
