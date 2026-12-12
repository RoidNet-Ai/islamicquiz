import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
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
    const progress = 'النتيجة: ٠  ·  السؤال: ١ من ١٠٠';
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
}
