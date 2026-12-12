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
        if (entry['kind'] != 'editorial_paraphrase') {
          expect(entry['anchors'], isNotEmpty, reason: q.id);
        }
      }
    }
  });
}
