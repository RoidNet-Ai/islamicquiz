// Giveaway guard: a key that is already in the question is not an answer.
//
// The citation audit proves the quotation exists, and the ask-versus-key guard
// proves the question asks for the thing the key states. Neither sees a question
// that hands the answer over inside the question itself: fq7_a16 read «كم تتربص
// المطلقة كما في قوله: «والمطلقات يتربصن بأنفسهن ثلاثة قروء»؟» with the key
// «ثلاثة قروء». Every word of the answer was on screen before the reader
// answered.
//
// This guard fails when the key appears in the stem as a whole word, after the
// same normalisation the rest of the suite uses. The fix is to ask something the
// quotation answers rather than something it contains - which surah, which
// ruling, who said it, what it forbids - or, when no reword keeps the passage on
// screen without the answer, to drop the item. There is no exemption list: an
// exemption list is a baseline by another name.
//
// One generated item had to be fixed by hand for this, gen_surah_97_3: it showed
// «ليلة القدر خير من ألف شهر» and asked which surah, so the surah's own name was
// inside the ayah. It now shows 97:5. If the generator is ever rerun from the
// King Fahd corpus, the fix belongs in tool/generate_quran_questions.py (skip an
// ayah that contains its own surah's name) - and until it is, this guard fails
// loudly if that item comes back.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

/// Diacritics and Quranic annotation marks carry no meaning for this check.
final _marks = RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06ED\u0640]');

String _norm(String s) => s.replaceAll(_marks, '');

/// A key may carry a preposition or an article the stem does not: «بالنبي
/// الأمي» against a stem that says «الرسول النبي الأمي», «التجارة عن تراض»
/// against «إلا أن تكون تجارة عن تراض». Comparing only the key as written left
/// that hole open, so the same answer is tried with its first word stripped.
List<String> _forms(String key) {
  final k = _norm(key).trim();
  final forms = <String>[k];
  final words = k.split(' ');
  const prefixes = ['وبال', 'وب', 'كال', 'بال', 'لل', 'ال', 'ب', 'ل', 'ك'];
  for (final p in prefixes) {
    if (words.first.startsWith(p) && words.first.length > p.length + 2) {
      forms.add([words.first.substring(p.length), ...words.skip(1)].join(' '));
      break;
    }
  }
  return forms.where((f) => f.length >= 4).toList();
}

bool _keyInStem(String key, String stem) {
  final s = _norm(stem);
  for (final k in _forms(key)) {
    // Whole word only: «النمل» inside «النملة» is a different word, and «الملك»
    // inside «الملكوت» is not the same answer.
    final pattern = RegExp(
        '(?<![\u0621-\u064A])${RegExp.escape(k)}(?![\u0621-\u064A])');
    if (pattern.hasMatch(s)) return true;
  }
  return false;
}

void main() {
  test('no question carries its own answer in the stem', () {
    final giveaways = <String>[];
    for (final q in allQuestions) {
      final key = q.options[q.answer];
      if (_keyInStem(key, q.q)) {
        giveaways.add('${q.id} (${q.cat}): ${q.q}\n  -> $key');
      }
    }
    expect(allQuestions.length, greaterThan(1000),
        reason: 'the scan must see the whole bank');
    expect(giveaways, isEmpty,
        reason: 'questions that state their own answer:\n'
            '${giveaways.join('\n')}');
  });
}
