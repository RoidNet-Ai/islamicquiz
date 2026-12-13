// The English side of the bank may render a label, a number or a fact. It may
// not render scripture.
//
// Three rules, each with its denominator:
//
//  1. No answer key is a quotation. A key presented as «...» would tell the
//     reader that a human rendering of a verse is the answer.
//  2. No English field of a Quran item quotes a verse. The Quran items ask
//     which surah an ayah occurs in, so the ayah stays in the Arabic stem and
//     the English line only names the surah.
//  3. No English field renders a passage, in any category. The Arabic stem
//     carries the quotation and the English line asks its question about it,
//     so no English rendering of a verse sits under the app's name.
//
// What this does not prove: that the English stem still asks a question the
// Arabic quotation answers. Only reading the two lines together shows that.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/translations_en.dart';

const _open = '«';
const _close = '»';

bool _quotes(String text) => text.contains(_open) || text.contains(_close);

void main() {
  final byId = {for (final q in allQuestions) q.id: q};

  test('no English answer key is a quotation', () {
    var checked = 0;
    final bad = <String>[];
    for (final e in translationsEn.entries) {
      for (final option in e.value.options) {
        checked++;
        if (_quotes(option)) bad.add('${e.key}: $option');
      }
    }
    expect(checked, greaterThan(2000), reason: 'checked $checked option fields');
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('no English field of a Quran item quotes a verse', () {
    var checked = 0;
    final bad = <String>[];
    for (final e in translationsEn.entries) {
      if (byId[e.key]!.cat != 'quran') continue;
      checked++;
      for (final field in [e.value.stem, e.value.why, ...e.value.options]) {
        if (_quotes(field)) bad.add('${e.key}: $field');
      }
    }
    // 160 generated surah items and 110 hand-written label and number items.
    expect(checked, 270, reason: 'checked $checked rendered Quran items');
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('no English field renders a passage at all', () {
    // The Arabic stem carries the quotation. The English line asks its
    // question about that quotation without rendering it, in every category:
    // a gloss of a verse in English is a translation of the Quran under the
    // app's name, whether or not it is the key.
    var checked = 0;
    final bad = <String>[];
    for (final e in translationsEn.entries) {
      for (final field in [e.value.stem, e.value.why, ...e.value.options]) {
        checked++;
        if (_quotes(field)) bad.add('${e.key}: $field');
      }
    }
    expect(checked, greaterThan(4000), reason: 'checked $checked English fields');
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
