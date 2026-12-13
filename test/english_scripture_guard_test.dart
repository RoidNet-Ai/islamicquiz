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
//  3. A gloss of a verse may only appear beside the Arabic quotation it
//     renders. The English line never introduces scripture the Arabic item
//     does not show.
//
// What this does not prove: that a gloss is an accurate rendering of the
// Arabic it sits beside. Only reading the two lines together shows that.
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

  test('an English gloss of a verse sits beside the Arabic quotation', () {
    var checked = 0;
    final bad = <String>[];
    for (final e in translationsEn.entries) {
      if (!_quotes(e.value.stem)) continue;
      checked++;
      final arabic = byId[e.key]!.q;
      // The Arabic stem may mark its quotation with «...», with straight
      // quotes, or with the phrase «قوله» that introduces it.
      final carries = _quotes(arabic) || arabic.contains('"') ||
          arabic.contains('قوله');
      if (!carries) {
        bad.add('${e.key}: the English stem quotes, the Arabic stem does not');
      }
    }
    expect(checked, 218, reason: 'checked $checked glossed stems');
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
