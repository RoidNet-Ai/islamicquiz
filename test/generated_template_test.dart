// Generated-item guard: every generated item's key must be the thing its
// template asks for, checked against the plain-text Quran, not against the
// generator's own bookkeeping.
//
// The citation audit proves each generated quote exists in the Uthmani corpus.
// It does not prove the key is the right completion, the right neighbouring
// ayah, or the right surah name. This does, for all 589 generated items:
//
//   gen_complete_S_A  stem + key == the whole ayah
//   gen_surah_S_A     key == the canonical name of surah S
//   gen_after_S_A     key == the ayah that follows (S, A) in the same surah
//   gen_before_S_A    key == the ayah that precedes (S, A) in the same surah
//   gen_member_S_A    key is a run of the ayah's own words
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

String clean(String s) {
  final map = {
    'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', 'ى': 'ي', 'ی': 'ي',
  };
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final m = map[c];
    if (m != null) {
      b.write(m);
      continue;
    }
    final code = r;
    if (code >= 0x0621 && code <= 0x064a && c != 'ـ') b.write(c);
  }
  return b.toString().replaceAll('ء', '').replaceAll(' ', '');
}

Map<String, String> plainQuran() {
  final out = <String, String>{};
  for (final line in File('test/fixtures/citations/quran-simple-clean.txt')
      .readAsLinesSync()) {
    final parts = line.trim().split('|');
    if (parts.length == 3) out['${parts[0]}:${parts[1]}'] = parts[2];
  }
  return out;
}

List<String> surahNames() {
  final raw = File('test/fixtures/citations/surah-names-canonical.json')
      .readAsStringSync();
  final decoded = jsonDecode(raw);
  if (decoded is List) return decoded.map((e) => '$e').toList();
  final map = (decoded as Map<String, dynamic>)['surahs'] as Map<String, dynamic>;
  final keys = map.keys.map(int.parse).toList()..sort();
  return [for (final k in keys) '${(map['$k'] as Map)['bank']}'];
}

void main() {
  test('every generated item keys what its template asks for', () {
    final plain = plainQuran();
    final names = surahNames();
    final bad = <String>[];
    var checked = 0;
    for (final q in allQuestions) {
      if (!q.id.startsWith('gen_')) continue;
      final parts = q.id.split('_');
      if (parts.length < 4) continue;
      final kind = parts[1];
      final s = int.parse(parts[2]);
      final a = int.parse(parts[3]);
      final key = q.options[q.answer];
      final ayah = plain['$s:$a'] ?? '';
      checked++;
      switch (kind) {
        case 'complete':
          final stem = q.q.split('\n').last.replaceAll('«', '').replaceAll('»', '');
          if (clean(stem + key) != clean(ayah)) {
            bad.add('${q.id}: «$stem» + «$key» != «$ayah»');
          }
        case 'surah':
          final want = names[s - 1];
          if (clean(key) != clean(want)) bad.add('${q.id}: «$key» vs «$want»');
        case 'after':
          final want = plain['$s:${a + 1}'];
          if (want == null || clean(key) != clean(want)) {
            bad.add('${q.id}: «$key» vs next «$want»');
          }
        case 'before':
          final want = a > 1 ? plain['$s:${a - 1}'] : null;
          if (want == null || clean(key) != clean(want)) {
            bad.add('${q.id}: «$key» vs previous «$want»');
          }
        case 'member':
          final ay = clean(ayah);
          if (!ay.contains(clean(key))) bad.add('${q.id}: «$key» not in «$ayah»');
      }
    }
    expect(checked, greaterThan(580), reason: 'checked $checked generated items');
    expect(bad, isEmpty, reason: bad.take(10).join('\n'));
    // Silence an unused-import warning when the file is edited in isolation.
    expect(math.max(1, 1), 1);
  });
}
