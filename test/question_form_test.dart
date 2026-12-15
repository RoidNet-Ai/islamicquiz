// Ask-versus-key guard: the question must ask for the thing the key states.
//
// The citation audit proves the quotation exists and the source line matches.
// It cannot see a question whose grammar asks for one thing while the key
// answers another: si7_s1 once read «بم أقسم الله» (by what did He swear) with
// the key «بأنهم لا يؤمنون حتى يحكموك» (what He swore to). Both are about 4:65,
// the quote is exact, and the item is still unanswerable: a student who knows
// the verse looks for «بربك» and finds nothing.
//
// This guard reads the interrogative at the head of each question and requires
// the key to be shaped like an answer to it.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

/// Latin digits count as a number in an answer (owner rule: 0-9 only).
const _digits = '0123456789';

/// Number words that can answer «كم». Stems, so prefixes and suffixes match.
const _numberWords = <String>[
  'واحد', 'اثن', 'ثلاث', 'أربع', 'خمس', 'ست', 'سبع', 'ثمان', 'تسع', 'عشر',
  'مائة', 'مئة', 'ألف', 'نصف', 'ربع', 'ثمن', 'ثلث', 'صفر', 'يوم', 'ليلة',
  'شهر', 'سنة', 'حول', 'قرء', 'قروء', 'أيام', 'أشهر', 'سنوات',
  'مرت', 'مرة', 'طلقت',
];

/// Verbs that idiomatically take «بأن» and so may be answered with a clause.
/// «بم وصف الله كذا» → «بأنه ...» is correct Arabic; «بم أقسم» → «بأنه ...» is
/// not, because أقسم takes the thing sworn by, not a clause. That difference is
/// the si7_s1 defect: the key has to be a noun for every other verb.
const _clauseVerbs = <String>[
  'وصف', 'أخبر', 'جعل', 'شبّه', 'شبه', 'نبّأ', 'عرّف', 'بيّن',
  'استجاب', 'وعد', 'أمر', 'طمأن',
];

/// Returns why [key] does not answer [question], or null when the pair is fine.
String? formDefect(String question, String key) {
  final q = question.trim();
  final a = key.trim();
  if (q.startsWith('بم ') || q.startsWith('بمِ')) {
    // «بم» asks for the thing itself, so the answer is a «بـ» or «كـ» phrase.
    if (!(a.startsWith('ب') || a.startsWith('ك'))) {
      return 'سؤال بـ«بم» ومفتاح لا يبدأ بـ«بـ/كـ»';
    }
    // A clause answer («بأن ...») only fits a verb that takes «بأن».
    final head = q.substring(0, q.length < 24 ? q.length : 24);
    final takesClause = _clauseVerbs.any(head.contains);
    if (a.startsWith('بأن') && !takesClause) {
      return 'سؤال بـ«بم» عن اسم ومفتاح جملة بـ«بأن»';
    }
  }
  if (q.startsWith('علام')) {
    if (!(a.startsWith('على') || a.startsWith('أن'))) {
      return 'سؤال بـ«علام» ومفتاح لا يبدأ بـ«على/أن»';
    }
  }
  if (q.startsWith('لماذا') || q.startsWith('لمَ ') || q.startsWith('لم ')) {
    if (!(a.startsWith('لأن') || (a.startsWith('ل') && !a.startsWith('لا ')))) {
      return 'سؤال بـ«لماذا» ومفتاح لا يبدأ بـ«لأن/لـ»';
    }
  }
  if (q.startsWith('هل ')) {
    if (!(a.startsWith('نعم') || a.startsWith('لا'))) {
      return 'سؤال بـ«هل» ومفتاح ليس «نعم» ولا «لا»';
    }
  }
  if (q.startsWith('كم ')) {
    final hasDigit =
        a.runes.any((r) => _digits.contains(String.fromCharCode(r)));
    final hasWord = _numberWords.any(a.contains);
    if (!hasDigit && !hasWord) {
      return 'سؤال بـ«كم» ومفتاح بلا عدد';
    }
  }
  if (q.startsWith('عمّ') || q.startsWith('عم ')) {
    // «عمّ نهى» asks for the thing forbidden, so the answer is an «عن» phrase.
    if (!a.startsWith('عن')) return 'سؤال بـ«عمّ» ومفتاح بلا «عن»';
  }
  if (q.startsWith('بأي')) {
    // «بأي لقب/لفظ/نداء» asks for a «بـ» phrase, not the bare word.
    if (!a.startsWith('ب')) {
      return 'سؤال بـ«بأي» ومفتاح بلا «بـ»';
    }
  }
  if (q.startsWith('ما الذي') || q.startsWith('ما هي') || q.startsWith('ما ')) {
    if (a.startsWith('بأن') || a.startsWith('بال') || a.startsWith('بل')) {
      return 'سؤال بـ«ما» ومفتاح جره حرف لا يليق به';
    }
  }
  return null;
}

void main() {
  test('the checker catches the sira defect it was written for', () {
    // The form si7_s1 shipped with before the sweep.
    expect(
      formDefect(
        'بم أقسم الله في قوله: «فلا وربك لا يؤمنون حتى يحكموك»؟',
        'بأنهم لا يؤمنون حتى يحكموك',
      ),
      isNotNull,
    );
    // The form it carries now.
    expect(
      formDefect(
        'ما الذي أقسم الله عليه في قوله: «فلا وربك لا يؤمنون حتى يحكموك»؟',
        'أنهم لا يؤمنون حتى يحكموك',
      ),
      isNull,
    );
  });

  test('every question asks for the thing its key states', () {
    final defects = <String>[];
    for (final q in allQuestions) {
      final why = formDefect(q.q, q.options[q.answer]);
      if (why != null) {
        defects.add('${q.id} (${q.cat}): $why\n  ${q.q}\n  -> ${q.options[q.answer]}');
      }
    }
    // The floor follows the bank down when duplicates are collapsed; it exists
    // so a scan that sees nothing fails instead of passing quietly.
    expect(allQuestions.length, greaterThan(1000),
        reason: 'the scan must see the whole bank');
    expect(defects, isEmpty, reason: defects.join('\n'));
  });
}
