// The written source line is what a reader checks the answer against, so the
// numbers on it must be the numbers of the citation behind it. A name spelled
// perfectly and attached to the wrong verse is the failure a reader cannot see.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

const _indic = '0123456789'; // Latin digits only (owner rule 2026-12-15)

List<int> _numbers(String text) {
  final out = <int>[];
  var current = '';
  for (final rune in text.runes) {
    final c = String.fromCharCode(rune);
    final i = _indic.indexOf(c);
    if (i >= 0) {
      current += '$i';
    } else if (current.isNotEmpty) {
      out.add(int.parse(current));
      current = '';
    }
  }
  if (current.isNotEmpty) out.add(int.parse(current));
  return out;
}

void main() {
  final items =
      (jsonDecode(
            File('test/fixtures/citations/verdicts.json').readAsStringSync(),
          ) as Map<String, dynamic>)['items']
          as Map<String, dynamic>;

  test('Quran source lines carry the ayah numbers of their reference', () {
    var checked = 0;
    final wrong = <String>[];
    for (final q in allQuestions) {
      final ref = (items[q.id] as Map<String, dynamic>?)?['ref'] as String?;
      if (ref == null || !ref.contains(':')) continue;
      if (ref.startsWith('m:') || ref.startsWith('h:')) continue;
      final wanted = <int>[];
      for (final locator in ref.split(',')) {
        if (!locator.contains(':')) continue;
        final ayah = locator.split(':').last;
        wanted.addAll(ayah.split('-').map(int.parse));
      }
      checked++;
      final written = _numbers(q.sourceAr);
      if (written.length != wanted.length ||
          !Iterable<int>.generate(wanted.length)
              .every((i) => written[i] == wanted[i])) {
        wrong.add('${q.id}: «${q.sourceAr}» vs $ref');
      }
    }
    expect(checked, greaterThan(900), reason: 'checked $checked lines');
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test('hadith source lines carry the number of their reference', () {
    var checked = 0;
    final wrong = <String>[];
    for (final q in allQuestions) {
      final ref = (items[q.id] as Map<String, dynamic>?)?['ref'] as String?;
      if (ref == null || !ref.startsWith('h:')) continue;
      final parts = ref.split(':');
      if (parts.length != 3) continue;
      checked++;
      final wanted = parts[2].replaceAll(RegExp(r'[a-z]$'), '');
      final written = _numbers(q.sourceAr);
      if (written.isEmpty || '${written.first}' != wanted) {
        wrong.add('${q.id}: «${q.sourceAr}» vs $ref');
      }
    }
    // The floor follows the bank. It fell from 99 to 78 when 22 duplicate
    // akhlaq items were collapsed, and to 65 when six aqida items went whose
    // keys their report did not carry (docs/content-dedupe.md). The guard still
    // has to see most of the hadith lines, or a scan that found nothing passes.
    expect(checked, greaterThan(60), reason: 'checked $checked lines');
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test(
    'hadith source lines name the collection their reference belongs to',
    () {
      const names = {
        'bukhari': 'صحيح البخاري',
        'muslim': 'صحيح مسلم',
        'tirmidhi': 'جامع الترمذي',
        'abudawud': 'سنن أبي داود',
      };
      final seen = <String>{};
      final wrong = <String>[];
      for (final q in allQuestions) {
        final ref = (items[q.id] as Map<String, dynamic>?)?['ref'] as String?;
        if (ref == null || !ref.startsWith('h:')) continue;
        final parts = ref.split(':');
        if (parts.length != 3) continue;
        final expected = names[parts[1]];
        if (expected == null) {
          wrong.add('${q.id}: unknown collection in $ref');
          continue;
        }
        seen.add(expected);
        if (!q.sourceAr.startsWith(expected)) {
          wrong.add('${q.id}: «${q.sourceAr}» vs $ref');
        }
      }
      // Every collection the app cites must actually appear, or this proves nothing.
      expect(seen, hasLength(names.length), reason: 'saw $seen');
      expect(wrong, isEmpty, reason: wrong.join('\n'));
    },
  );
}
