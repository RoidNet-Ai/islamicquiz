// The English rendering may never move a correct answer, and may never be
// written for an item that does not exist.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/translations_en.dart';

void main() {
  final byId = {for (final q in allQuestions) q.id: q};

  test('every translation belongs to a real question', () {
    expect(translationsEn, isNotEmpty, reason: 'the translations are the subject of this test');
    final missing = translationsEn.keys.where((id) => !byId.containsKey(id));
    expect(missing, isEmpty, reason: 'no such question: ${missing.join(', ')}');
  });

  test('every translation keeps the answer where the Arabic put it', () {
    expect(translationsEn, isNotEmpty, reason: 'the translations are the subject of this test');
    final wrong = <String>[];
    for (final e in translationsEn.entries) {
      final q = byId[e.key]!;
      if (e.value.answer != q.answer) {
        wrong.add('${e.key}: Arabic ${q.answer}, English ${e.value.answer}');
      }
      if (e.value.options.length != q.options.length) {
        wrong.add('${e.key}: ${q.options.length} options, '
            '${e.value.options.length} rendered');
      }
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test('no rendered field is empty and none is still Arabic', () {
    expect(translationsEn, isNotEmpty, reason: 'the translations are the subject of this test');
    final bad = <String>[];
    final arabic = RegExp(r'[\u0621-\u064a]');
    for (final e in translationsEn.entries) {
      final fields = [e.value.stem, e.value.why, ...e.value.options];
      for (final f in fields) {
        if (f.trim().isEmpty) bad.add('${e.key}: empty field');
        if (arabic.hasMatch(f)) {
          bad.add('${e.key}: Arabic left in an English field: $f');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('every entry says what its stem is made of', () {
    const allowed = {'verse', 'hadith', 'summary'};
    final bad = <String>[];
    for (final e in translationsEn.entries) {
      if (!allowed.contains(e.value.provenance)) {
        bad.add('${e.key}: ${e.value.provenance}');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
    // Fiqh is verse-stated and the sira pilot is hadith-based; the summaries
    // are the Quran items whose key is the Mushaf's own structure (a count, an
    // order, a numbering), which quotes no revelation. A summary appearing
    // outside that group would change this split.
    final verse = translationsEn.values
        .where((e) => e.provenance == 'verse')
        .length;
    final hadith = translationsEn.values
        .where((e) => e.provenance == 'hadith')
        .length;
    final summary = translationsEn.values
        .where((e) => e.provenance == 'summary')
        .length;
    expect(verse, 621);
    expect(hadith, 64);
    expect(summary, 17);
  });

  test('the rendered set is what we think it is', () {
    // This number moves only when items are translated, so a silent drop shows.
    expect(translationsEn.length, 702);
  });
}
