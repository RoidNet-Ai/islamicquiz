// Arabic copy must end its sentences on a full stop, and the Arabic decimal
// separator belongs only between digits.
//
// A sentence that trails off on «،» reads as if it were cut off, and «٫» used
// between clauses instead of a full stop reads as a typo in a quiz about
// scripture. Both are easy to introduce and invisible in code review, so this
// checks the runtime strings, the whole question bank, the guide and the store
// copy.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/guide.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';

const _arabicComma = '\u060C';
const _decimalSeparator = '\u066B';

/// A sentence that ends on a comma instead of a full stop.
bool endsOnComma(String value) {
  final trimmed = value.trimRight();
  return trimmed.endsWith(_arabicComma) || trimmed.endsWith(',');
}

/// A decimal separator that is not sitting between two digits.
List<String> strayDecimalSeparators(String value) {
  final found = <String>[];
  for (var i = 0; i < value.length; i++) {
    if (value[i] != _decimalSeparator) continue;
    final before = i > 0 ? value[i - 1] : '';
    final after = i + 1 < value.length ? value[i + 1] : '';
    final digits = RegExp(r'^[0-9\u0660-\u0669]$');
    if (!digits.hasMatch(before) || !digits.hasMatch(after)) {
      found.add(value);
    }
  }
  return found;
}

void main() {
  test('no UI string ends a sentence on a comma', () {
    expect(S.debugTable['ar'], isNotEmpty, reason: 'the strings table is the subject of this test');
    final problems = <String>[];
    for (final locale in S.debugTable.entries) {
      for (final entry in locale.value.entries) {
        if (endsOnComma(entry.value)) {
          problems.add('${locale.key}:${entry.key} = ${entry.value}');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('no UI string misuses the Arabic decimal separator', () {
    expect(S.debugTable['ar'], isNotEmpty, reason: 'the strings table is the subject of this test');
    final problems = <String>[];
    for (final locale in S.debugTable.entries) {
      for (final entry in locale.value.entries) {
        problems.addAll(strayDecimalSeparators(entry.value));
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('no question, explanation, option or citation ends on a comma', () {
    expect(allQuestions, isNotEmpty, reason: 'the bank is the subject of this test');
    final problems = <String>[];
    for (final q in allQuestions) {
      for (final text in [q.q, q.why, q.sourceAr, q.sourceEn, ...q.options]) {
        if (endsOnComma(text)) problems.add('${q.id}: ${text.trimRight()}');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('no question text misuses the Arabic decimal separator', () {
    expect(allQuestions, isNotEmpty, reason: 'the bank is the subject of this test');
    final problems = <String>[];
    for (final q in allQuestions) {
      for (final text in [q.q, q.why, q.sourceAr, q.sourceEn, ...q.options]) {
        problems.addAll(strayDecimalSeparators(text));
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('the guide and the store copy follow the same rules', () {
    expect(guideSections, isNotEmpty, reason: 'the guide is the subject of this test');
    final problems = <String>[];
    for (final entry in guideSections) {
      for (final text in [
        entry.titleAr,
        entry.titleEn,
        entry.bodyAr,
        entry.bodyEn,
      ]) {
        if (endsOnComma(text)) problems.add('guide: ${text.trimRight()}');
        problems.addAll(strayDecimalSeparators(text));
      }
    }
    for (final file in [
      'fastlane/metadata/android/ar/full_description.txt',
      'fastlane/metadata/android/ar/short_description.txt',
    ]) {
      final text = File(file).readAsStringSync();
      for (final line in text.split('\n')) {
        if (endsOnComma(line)) problems.add('$file: ${line.trimRight()}');
        problems.addAll(strayDecimalSeparators(line));
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
