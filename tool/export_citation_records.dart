// Exports the exact quiz records for the offline audit without a Flutter app.
import 'dart:convert';
import 'dart:io';

import 'package:islamicquiz/core/questions.dart';

void main() {
  final baseline = jsonDecode(
    File('test/fixtures/citations/verdicts.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final items = baseline['items'] as Map<String, dynamic>;
  stdout.write(
    jsonEncode([
      for (final q in allQuestions)
        {
          'ref': _reference(q, items[q.id]?['ref'] as String?),
          if (items[q.id]?['proof'] != null) 'proof': items[q.id]['proof'],
          'values': [
            q.id,
            q.cat,
            q.q,
            q.options,
            q.answer,
            q.why,
            q.sourceAr,
            q.sourceEn,
            q.sourceLinks,
          ],
        },
    ]),
  );
}

String _reference(Q q, String? priorRef) {
  if (q.sourceLinks.every((link) => Uri.parse(link).host == 'quran.com')) {
    return q.sourceLinks
        .map((link) => Uri.parse(link).pathSegments.join(':'))
        .join(',');
  }
  if (q.sourceLinks.length == 1 &&
      Uri.parse(q.sourceLinks.single).host == 'sunnah.com') {
    return 'h:${Uri.parse(q.sourceLinks.single).pathSegments.single}';
  }
  if (priorRef != null && priorRef.startsWith('m:')) return priorRef;
  throw StateError('Add a reviewed edition rule for ${q.id} before exporting.');
}
