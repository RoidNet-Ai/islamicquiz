import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';

// Owner rule 2026-12-15: Latin digits (0-9) everywhere, Arabic UI and
// content included; never Arabic-Indic digits.
void main() {
  test('Arabic UI strings and content use Latin digits only', () {
    final indic = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');
    for (final entry in S.debugTable['ar']!.entries) {
      expect(entry.value, isNot(matches(indic)), reason: entry.key);
    }
    for (final q in allQuestions) {
      for (final text in [q.q, ...q.options, q.why, q.sourceAr]) {
        expect(text, isNot(matches(indic)), reason: q.id);
      }
    }
    expect(S('ar').numerals('12.5%', decimal: true), '12.5%');
    expect(S('en').numerals('12.5%', decimal: true), '12.5%');
    expect(S('ar').digits(1136), '1136');
  });
}
