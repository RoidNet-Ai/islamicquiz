// Qualifier guard: a fiqh answer must say where it comes from.
//
// A fiqh item can be true and still unusable: «ما حكم بيع الخمر؟» states a
// ruling with no source, and a reader cannot tell whether it is the verse, the
// hadith, or one school's answer. The citation audit proves the report exists;
// it cannot see that the question never names it.
//
// So every fiqh item whose source line cites a verse or a hadith must name that
// source in its stem: the surah or the verse, or the hadith and who narrated
// it. An occasion is not a source - «ليلة المعراج» tells the reader when, not
// where to look - which is why fi40_e2 had to be reworded rather than excused.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

/// Phrases that name a source in a stem. Kept narrow on purpose: a marker here
/// means the reader has somewhere to look, so adding a word to this list is
/// loosening the guard and should be argued for, not slipped in.
const _sourceMarkers = <String>[
  'في الحديث',
  'في هذه الرواية',
  'في الرواية',
  'في حديث',
  'الحديث',
  'الرواية',
  'في الآية',
  'الآية',
  'آية',
  'في قوله',
  'في سورة',
  'سورة',
  'في القرآن',
  'كما ورد',
  'ورد في',
  'النبي ﷺ',
  'رسول الله',
  'السنّة',
  'السنة النبوية',
];

bool _citesScripture(Q q) {
  if (q.sourceLinks.any((l) => l.contains('quran.com'))) return true;
  const collections = ['حديث', 'صحيح', 'سنن', 'جامع', 'مسند', 'موطأ'];
  return collections.any(q.sourceAr.contains);
}

void main() {
  test('every fiqh answer names the source it comes from', () {
    final fiqh = allQuestions.where((q) => q.cat == 'fiqh').toList();
    final citing = fiqh.where(_citesScripture).toList();
    expect(citing.length, greaterThan(90),
        reason: 'the scan must see the fiqh items that cite scripture');

    final missing = <String>[];
    for (final q in citing) {
      if (!_sourceMarkers.any(q.q.contains)) {
        missing.add('${q.id}: ${q.q}\n  -> ${q.options[q.answer]}\n'
            '  source: ${q.sourceAr}');
      }
    }
    expect(missing, isEmpty,
        reason: 'fiqh items citing scripture without naming it:\n'
            '${missing.join('\n')}');
  });
}
