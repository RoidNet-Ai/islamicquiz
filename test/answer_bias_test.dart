import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

// Guard against longest-answer bias: the correct option must not be the
// strictly longest option in more than 45% of questions.
void main() {
  test('quiz: no longest-answer bias', () {
    var flagged = 0;
    for (final q in allQuestions) {
      final lens = q.options.map((o) => o.length).toList();
      final others = [
        for (var i = 0; i < lens.length; i++)
          if (i != q.answer) lens[i],
      ];
      if (lens[q.answer] > others.reduce(max)) flagged++;
    }
    expect(
      flagged / allQuestions.length,
      lessThanOrEqualTo(0.45),
      reason:
          '$flagged of ${allQuestions.length} correct answers are the longest option',
    );
  });

  test('quiz: every category spreads the key across all four positions', () {
    for (final cat in cats) {
      final qs = byCat(cat);
      if (qs.length < 20) continue;
      final counts = List<int>.filled(4, 0);
      for (final q in qs) {
        counts[q.answer]++;
      }
      for (var slot = 0; slot < 4; slot++) {
        final share = counts[slot] / qs.length;
        expect(
          share,
          inInclusiveRange(0.15, 0.35),
          reason: '$cat position ${slot + 1} holds $share of ${qs.length}',
        );
      }
    }
  });

  test('quiz: the key does not fall into a repeating cycle', () {
    expect(cats, isNotEmpty, reason: 'the categories are the subject of this test');
    for (final cat in cats) {
      final answers = byCat(cat).map((q) => q.answer).toList();
      if (answers.length < 12) continue;
      // A coincidence of two alike pairs is normal; three repeats in a row is
      // a cycle someone will learn.
      for (var period = 1; period <= 4; period++) {
        for (var i = 0; i + period * 3 <= answers.length; i++) {
          final first = answers.sublist(i, i + period);
          final second = answers.sublist(i + period, i + period * 2);
          final third = answers.sublist(i + period * 2, i + period * 3);
          expect(
            first == second && second == third,
            isFalse,
            reason:
                '$cat repeats the pattern $first three times at index $i '
                'with period $period',
          );
        }
      }
    }
  });
}
