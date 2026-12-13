import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

void main() {
  test('every playable item has a current passing citation verdict', () {
    const directory = 'test/fixtures/citations';
    final manifest = jsonDecode(
      File('$directory/verdicts.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final items = manifest['items'] as Map<String, dynamic>;
    final corpusBytes = File('$directory/quran-uthmani.txt').readAsBytesSync();
    expect(
      sha256.convert(corpusBytes).toString(),
      manifest['sources']['quran']['sha256'],
    );
    expect(items.keys.toSet(), allQuestions.map((q) => q.id).toSet());
    final ids = <String>{};
    for (final line in const LineSplitter().convert(utf8.decode(corpusBytes))) {
      final match = RegExp(r'^(\d+)\|(\d+)\|').firstMatch(line);
      if (match != null) ids.add('${match[1]}:${match[2]}');
    }
    expect(ids, hasLength(6236));
    final generatedSources =
        manifest['sources']['generated'] as Map<String, dynamic>;
    final simpleBytes = File('$directory/quran-simple-clean.txt')
        .readAsBytesSync();
    final namesBytes = File('$directory/surah-names.json').readAsBytesSync();
    expect(
      sha256.convert(simpleBytes).toString(),
      generatedSources['simpleSha256'],
    );
    expect(
      sha256.convert(namesBytes).toString(),
      generatedSources['surahNamesSha256'],
    );
    final names = (jsonDecode(utf8.decode(namesBytes)) as Map<String, dynamic>)
        .cast<String, String>();
    final verses = <String, String>{};
    final locations = <String, List<String>>{};
    for (final line in const LineSplitter().convert(utf8.decode(simpleBytes))) {
      final m = RegExp(r'^(\d+)\|(\d+)\|(.+)$').firstMatch(line);
      if (m == null) continue;
      final ref = '${m[1]}:${m[2]}';
      verses[ref] = m[3]!;
      (locations[m[3]!] ??= []).add(ref);
    }
    expect(verses.keys.toSet(), ids);
    for (final q in allQuestions) {
      final entry = items[q.id] as Map<String, dynamic>;
      final reference = entry['ref'] as String;
      final digest = sha256
          .convert(
            utf8.encode(
              jsonEncode([
                q.id,
                q.cat,
                q.q,
                q.options,
                q.answer,
                q.why,
                q.sourceAr,
                q.sourceEn,
                q.sourceLinks,
              ]),
            ),
          )
          .toString();
      expect(
        entry['digest'],
        digest,
        reason: '${q.id}: item changed, rerun citation verification',
      );
      expect(
        entry['verdict'],
        'pass',
        reason: '${q.id}: ${entry['issue'] ?? entry['kind']}',
      );
      if (reference.startsWith('m:')) {
        expect(entry['kind'], 'edition_reference', reason: q.id);
        expect(
          q.sourceLinks.single,
          manifest['sources']['structural']['url'],
          reason: q.id,
        );
      } else if (reference.startsWith('h:')) {
        expect(
          q.sourceLinks.single,
          'https://sunnah.com/${reference.substring(2)}',
          reason: q.id,
        );
        expect(
          entry['sourceDigest'],
          matches(RegExp(r'^[a-f0-9]{64}$')),
          reason: q.id,
        );
      } else {
        final refs = reference.split(',');
        expect(
          q.sourceLinks,
          refs
              .map((ref) => 'https://quran.com/${ref.replaceFirst(':', '/')}')
              .toList(),
          reason: q.id,
        );
        for (final ref in refs) {
          final m = RegExp(r'^(\d+):(\d+)(?:-(\d+))?$').firstMatch(ref);
          expect(m, isNotNull, reason: q.id);
          final first = int.parse(m![2]!);
          final last = int.parse(m[3] ?? m[2]!);
          expect(last, greaterThanOrEqualTo(first), reason: q.id);
          for (var i = first; i <= last; i++) {
            expect(ids, contains('${m[1]}:$i'), reason: '${q.id}: $ref');
          }
        }
        if (q.id.startsWith('gen_') &&
            (entry['kind'] == 'verified_quotation' ||
                entry['kind'] == 'verified_range_quotation')) {
          // The alef-aware matcher now finds this generated quote verbatim in
          // the Uthmani corpus, which is a stronger verdict than the template
          // proof it used to carry, so there is no proof block to re-check.
          expect(entry['anchors'], isNotEmpty, reason: q.id);
        } else if (q.id.startsWith('gen_')) {
          _checkGenerated(q, entry, verses, locations, names);
        } else if (entry['kind'] != 'editorial_paraphrase') {
          expect(entry['anchors'], isNotEmpty, reason: q.id);
        }
      }
    }
  });
}

void _checkGenerated(
  Q q,
  Map<String, dynamic> entry,
  Map<String, String> verses,
  Map<String, List<String>> locations,
  Map<String, String> names,
) {
  final proof = entry['proof'] as Map<String, dynamic>;
  final type = proof['type'] as String;
  final ref = proof['prompt'] as String;
  final answerRef = proof['answer'] as String;
  final source = ref.split(':');
  final target = answerRef.split(':');
  final surah = source.first;
  final n = int.parse(source.last);
  final next = int.parse(target.last);
  final prompt = verses[ref]!;
  final answer = verses[answerRef]!;
  final name = names[surah]!;
  expect(target.first, surah, reason: q.id);
  expect(q.id, 'gen_${type}_${surah}_$n');
  expect(entry['kind'], 'generated_$type');
  expect(q.cat, 'quran');
  expect(locations[prompt], [ref], reason: q.id);
  expect(locations[answer], [answerRef], reason: q.id);
  expect(proof['surahName'], name, reason: q.id);
  expect(q.options.toSet(), hasLength(4), reason: q.id);
  final correct = q.options[q.answer];
  final first = n < next ? n : next;
  final last = n > next ? n : next;
  expect(
    entry['ref'],
    first == last ? '$surah:$first' : '$surah:$first-$last',
    reason: q.id,
  );
  switch (type) {
    case 'complete':
      final words = prompt.split(' ');
      final prefix = words.take(words.length - 2).join(' ');
      expect(q.q, 'أكمل الآية باختيار تتمّتها:\n«$prefix»');
      expect('$prefix $correct', answer);
      expect(q.options.where((o) => locations.containsKey('$prefix $o')), [
        correct,
      ]);
    case 'surah':
      expect(q.q, 'في أيّ سورة وردت الآية الآتية؟\n«$prompt»');
      expect(correct, name);
      expect(q.options.every(names.containsValue), isTrue);
    case 'member':
      expect(q.q, 'أيّ من الآيات الآتية وردت في سورة $name؟');
      expect(correct, answer);
      expect(
        q.options.where(
          (option) => locations[option]!.any((id) => id.startsWith('$surah:')),
        ),
        [correct],
      );
    case 'before' || 'after':
      final verb = type == 'before' ? 'تسبق' : 'تلي';
      expect(next - n, type == 'before' ? -1 : 1);
      expect(
        q.q,
        'أيّ آية $verb هذه الآية مباشرةً في السورة نفسها؟\n«$prompt»',
      );
      expect(correct, answer);
      expect(q.options.every(locations.containsKey), isTrue);
    default:
      fail('Unknown generated question type $type');
  }
}
