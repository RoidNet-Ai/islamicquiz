// Latin digits only (owner rule 2026-12-15): numerals() folds any
// Arabic-Indic digit to 0-9 and never converts the other way.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';

void main() {
  final ar = S('ar');

  test('Latin digits and decimal points are untouched in Arabic', () {
    expect(ar.numerals('4.5', decimal: true), '4.5');
    expect(ar.numerals('4.5'), '4.5');
    expect(ar.numerals('السؤال 4 من 10.', decimal: true), 'السؤال 4 من 10.');
  });

  test('Arabic-Indic input is folded to Latin digits', () {
    expect(ar.numerals('\u0664.\u0665', decimal: true), '4.5');
    expect(ar.numerals('\u0661\u0662\u0663'), '123');
  });

  test('English is untouched', () {
    expect(S('en').numerals('4.5', decimal: true), '4.5');
  });
}
