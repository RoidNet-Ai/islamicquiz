import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

void main() {
  test('all playable questions cite a source in both languages', () {
    expect(allQuestions.length, greaterThanOrEqualTo(10));
    for (final q in allQuestions) {
      expect(q.sourceAr.trim(), isNotEmpty, reason: q.id);
      expect(q.sourceEn.trim(), isNotEmpty, reason: q.id);
      expect(q.sourceLinks, isNotEmpty, reason: q.id);
      for (final link in q.sourceLinks) {
        final url = Uri.parse(link);
        expect(url.scheme, 'https', reason: q.id);
        expect(
          ['quran.com', 'sunnah.com', 'github.com'],
          contains(url.host),
          reason: q.id,
        );
      }
    }
  });

  test('questions: valid structure, unique ids, spread answers', () {
    final ids = allQuestions.map((q) => q.id).toSet();
    expect(ids.length, allQuestions.length);
    for (final q in allQuestions) {
      expect(q.options.length, 4, reason: q.id);
      expect(q.answer, inInclusiveRange(0, 3), reason: q.id);
      expect(q.q.length, greaterThan(10), reason: q.id);
      expect(q.why.length, greaterThan(12), reason: q.id);
    }
    final letters = allQuestions.map((q) => q.answer);
    for (var i = 0; i < 4; i++) {
      expect(
        letters.where((a) => a == i).length,
        greaterThan(0),
      ); // letters spread
    }
  });

  test('playable prompts are distinct after Arabic text normalization', () {
    expect(allQuestions, isNotEmpty, reason: 'the bank is the subject of this test');
    final seen = <String, String>{};
    for (final q in allQuestions) {
      final key = q.q
          .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
          .replaceAll(RegExp(r'[أإآ]'), 'ا')
          .replaceAll('ى', 'ي')
          .replaceAll(RegExp(r'[^ء-يA-Za-z0-9]'), '');
      expect(seen[key], isNull, reason: '${q.id} duplicates ${seen[key]}');
      seen[key] = q.id;
    }
  });

  test('daily challenge returns 10 questions deterministically per day', () {
    final a = dailyChallenge(DateTime(2026, 3, 5));
    final b = dailyChallenge(DateTime(2026, 3, 5));
    expect(a.length, 10);
    expect(a.map((q) => q.id).toList(), b.map((q) => q.id).toList());
    final c = dailyChallenge(DateTime(2026, 3, 6));
    expect(c.map((q) => q.id).toList(), isNot(a.map((q) => q.id).toList()));
  });

  test('a neighbour-verse question never answers with the quoted verse', () {
    String bare(String text) => text
        .replaceAll(RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06ED]'), '')
        .replaceAll(RegExp(r'[\u00AB\u00BB".,\u060C\u061F?!:()\[\]]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final generated = generatedQuranQuestions
        .where((q) => q.id.startsWith('gen_before_') || q.id.startsWith('gen_after_'))
        .toList();
    expect(generated, isNotEmpty,
        reason: 'no neighbour-verse question exists, so this test would pass over nothing');
    final problems = <String>[];
    for (final q in generated) {
      final quote = RegExp(r'\u00AB([^\u00BB]+)\u00BB')
          .firstMatch(q.q)
          ?.group(1);
      if (quote == null) continue;
      final answer = bare(q.options[q.answer]);
      final quoted = bare(quote);
      // ثم كلا سوف تعلمون against كلا سوف تعلمون reads as the same verse twice.
      if (answer == quoted ||
          (quoted.endsWith(answer) && quoted.length - answer.length <= 3)) {
        problems.add('${q.id}: answer repeats the quoted verse');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('a daily set draws from every category, not one block of the bank', () {
    for (final day in [
      DateTime(2026, 12, 13),
      DateTime(2026, 12, 14),
      DateTime(2026, 12, 20),
    ]) {
      final qs = dailyChallenge(day);
      expect(qs, hasLength(10));
      expect(qs.map((q) => q.id).toSet(), hasLength(10));
      expect(
        qs.map((q) => q.cat).toSet().length,
        greaterThanOrEqualTo(5),
        reason: '$day drew ${qs.map((q) => q.cat).toList()}',
      );
    }
  });
}
