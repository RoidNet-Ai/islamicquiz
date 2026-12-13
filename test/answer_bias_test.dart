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
}
