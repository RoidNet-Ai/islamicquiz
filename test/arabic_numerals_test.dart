import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';

void main() {
  test('Arabic UI strings, questions, choices, explanations and citations use no Latin digits', () {
    final latin = RegExp(r'[0-9]');
    for (final entry in S.debugTable['ar']!.entries) {
      expect(entry.value, isNot(matches(latin)), reason: entry.key);
    }
    for (final q in allQuestions) {
      for (final text in [q.q, ...q.options, q.why, q.sourceAr]) {
        expect(text, isNot(matches(latin)), reason: q.id);
      }
    }
    expect(S('ar').numerals('12.5%', decimal: true), '١٢٫٥%');
    expect(S('en').numerals('12.5%', decimal: true), '12.5%');
  });
}
