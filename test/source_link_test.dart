// Every printed source reference must agree with the link that backs it.
//
// A question shows "القرآن الكريم: سورة القصص، 52" and links quran.com/28/52.
// If the two ever drift apart the reader follows a link that does not show the
// cited passage, so this test keeps them in step. It is offline and uses only
// the bank itself.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

const _arabicDigits = '\u0660\u0661\u0662\u0663\u0664\u0665\u0666\u0667\u0668\u0669';

/// Latin digits of [text], with Arabic-Indic digits folded in.
String _digits(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    final c = String.fromCharCode(rune);
    final a = _arabicDigits.indexOf(c);
    out.write(a >= 0 ? a : c);
  }
  return out.toString();
}

/// The numbers a link stands for that also appear in the printed reference.
///
/// A Quran link carries the surah number, but the printed line names the surah
/// instead, so only the ayah numbers are compared here; that a surah number and
/// its name agree is covered by the citation audit, which checks the text.
List<String> _linkNumbers(Uri uri) {
  final numbers = <String>[];
  if (uri.host == 'quran.com') {
    final ayah = uri.pathSegments.last;
    for (final n in ayah.split('-')) {
      if (RegExp(r'^\d+$').hasMatch(n)) numbers.add(n);
    }
  } else if (uri.host == 'sunnah.com') {
    // /bukhari:8 and /muslim:4a
    final m = RegExp(r'(\d+)').firstMatch(uri.path);
    if (m != null) numbers.add(m.group(1)!);
  }
  return numbers;
}

void main() {
  test('every question links to a source', () {
    expect(allQuestions, isNotEmpty, reason: 'the bank is the subject of this test');
    final missing = allQuestions.where((q) => q.sourceLinks.isEmpty).toList();
    expect(missing.map((q) => q.id).toList(), isEmpty);
  });

  test('each printed reference matches its link', () {
    expect(allQuestions, isNotEmpty, reason: 'the bank is the subject of this test');
    final problems = <String>[];
    for (final q in allQuestions) {
      final printed = '${_digits(q.sourceAr)} ${_digits(q.sourceEn)}';
      for (final link in q.sourceLinks) {
        final uri = Uri.parse(link);
        for (final number in _linkNumbers(uri)) {
          final whole = RegExp('(?<![0-9])$number(?![0-9])');
          if (!whole.hasMatch(printed)) {
            problems.add(
              '${q.id}: link $link wants $number, printed "$printed"',
            );
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.take(20).join('\n'));
  });
}
