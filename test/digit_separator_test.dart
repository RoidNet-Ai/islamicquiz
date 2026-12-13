// A full stop stays a full stop. Only a dot sitting between two digits becomes
// the Arabic decimal separator, and only when the caller asks for one.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';

void main() {
  final ar = S('ar');

  test('a dot between two digits becomes the decimal separator', () {
    expect(ar.numerals('4.5', decimal: true), '٤٫٥');
  });

  test('a sentence keeps its full stop', () {
    expect(ar.numerals('انتهت الجملة.'), 'انتهت الجملة.');
    expect(ar.numerals('السؤال 4 من 10.', decimal: true), 'السؤال ٤ من ١٠.');
  });

  test('without decimal: true a dot is left alone', () {
    expect(ar.numerals('4.5'), '٤.٥');
  });

  test('English is untouched', () {
    expect(S('en').numerals('4.5', decimal: true), '4.5');
  });
}
