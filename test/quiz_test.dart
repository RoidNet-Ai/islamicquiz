import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

void main() {
  test('questions: 600 originals across 6 categories and 3 levels', () {
    expect(allQuestions.length, greaterThanOrEqualTo(1040));
    for (final c in cats) {
      expect(byCat(c).length, greaterThanOrEqualTo(170), reason: c);
      expect(byCatLevel(c, 1).isNotEmpty, true, reason: '$c easy');
      expect(byCatLevel(c, 2).isNotEmpty, true, reason: '$c medium');
      expect(byCatLevel(c, 3).isNotEmpty, true, reason: '$c hard');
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
      expect(letters.where((a) => a == i).length,
          greaterThan(20)); // letters spread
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
}
