// The King Fahd name list spells a final alif maqsura as ya, which put
// «الشوري» on the source line of an explanation. Names are now checked against
// a canonical list from the Quran.com chapters API. Alef forms are normalised
// because editions differ there; ى and ي never are, because that difference is
// the defect this guard exists for.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

String _norm(String text) {
  final out = StringBuffer();
  for (final rune in text.trim().runes) {
    final c = String.fromCharCode(rune);
    if (RegExp(r'[\u064B-\u0652\u0670\u0640]').hasMatch(c)) continue;
    out.write('أإآٱ'.contains(c) ? 'ا' : c);
  }
  return out.toString();
}

Map<String, dynamic> _read(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final app = _read('test/fixtures/citations/surah-names.json');
  final canonicalRaw =
      _read('test/fixtures/citations/surah-names-canonical.json');
  final canonical = <String, String>{
    for (final e in (canonicalRaw['surahs'] as Map<String, dynamic>).entries)
      e.key: (e.value as Map)['bank'] as String,
  };

  test('the canonical list covers all 114 surahs', () {
    expect(canonical.length, 114);
    for (var i = 1; i <= 114; i++) {
      expect(canonical['$i'], isNotNull, reason: 'surah $i missing');
    }
  });

  test('every surah name in the app matches the canonical spelling', () {
    expect(app.length, 114);
    final wrong = <String>[];
    for (var i = 1; i <= 114; i++) {
      final a = app['$i'] as String?;
      final c = canonical['$i'];
      expect(a, isNotNull, reason: 'app is missing surah $i');
      if (_norm(a!) != _norm(c!)) wrong.add('$i: app «$a» vs canonical «$c»');
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test('every Quran source line names the surah its reference belongs to', () {
    final items =
        (_read('test/fixtures/citations/verdicts.json')['items']
            as Map<String, dynamic>);
    final byName = {
      for (final e in app.entries) _norm(e.value as String): int.parse(e.key),
    };
    var checked = 0;
    final wrong = <String>[];
    for (final q in allQuestions) {
      final entry = items[q.id] as Map<String, dynamic>?;
      final ref = entry?['ref'] as String?;
      if (ref == null || !ref.contains(':')) continue;
      if (ref.startsWith('m:') || ref.startsWith('h:')) continue;
      final m = RegExp(r'سورة\s+(.+?)[،,]').firstMatch(q.sourceAr);
      if (m == null) continue;
      final surah = byName[_norm(m.group(1)!)];
      if (surah == null) continue;
      checked++;
      final reference = int.parse(ref.split(':').first);
      if (surah != reference) {
        wrong.add(
          '${q.id}: «${m.group(1)}» is surah $surah, reference is $ref',
        );
      }
    }
    expect(checked, greaterThan(800), reason: 'checked $checked source lines');
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test('every surah has an English name, and no two share one', () {
    final ar = jsonDecode(File('test/fixtures/citations/surah-names.json').readAsStringSync())
        as Map<String, dynamic>;
    final en = jsonDecode(File('test/fixtures/citations/surah-names-en.json').readAsStringSync())
        as Map<String, dynamic>;
    final missing = ar.values.where((name) => !en.containsKey(name)).toList();
    expect(missing, isEmpty, reason: 'no English name for: ${missing.join(', ')}');
    final seen = <String, String>{};
    final collisions = <String>[];
    en.forEach((arabic, english) {
      final name = english as String;
      final other = seen[name];
      if (other != null) collisions.add('$name: $other and $arabic');
      seen[name] = arabic;
    });
    expect(collisions, isEmpty, reason: collisions.join('\n'));
    // A surah name is a label, not scripture: the table must stay a one-to-one
    // transliteration list, so a reader can never be handed two names for one.
    expect(en.length, ar.length);
  });
}
