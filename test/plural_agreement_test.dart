// Arabic counts a noun differently at one, two, three to ten, and eleven and
// up. A number glued to one fixed noun is wrong at most values, so every
// counted label is asked for its form at the boundaries.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';

void main() {
  final ar = S('ar');
  final en = S('en');

  test('a counted question label agrees with its number', () {
    expect(ar.countLabel(1, 'questions_count'), 'سؤال واحد');
    expect(ar.countLabel(2, 'questions_count'), 'سؤالان');
    expect(ar.countLabel(3, 'questions_count'), '٣ أسئلة');
    expect(ar.countLabel(10, 'questions_count'), '١٠ أسئلة');
    expect(ar.countLabel(11, 'questions_count'), '١١ سؤالًا');
    expect(ar.countLabel(100, 'questions_count'), '١٠٠ سؤالًا');
    // The compound number follows its last part, not its size, but only the
    // number one itself is singular and only two itself is dual: 101 and 102
    // take the eleven-and-up form, not the one and two forms.
    expect(ar.countLabel(101, 'questions_count'), '١٠١ سؤالًا');
    expect(ar.countLabel(102, 'questions_count'), '١٠٢ سؤالًا');
    expect(ar.countLabel(103, 'questions_count'), '١٠٣ أسئلة');
    expect(ar.countLabel(110, 'questions_count'), '١١٠ أسئلة');
    expect(ar.countLabel(111, 'questions_count'), '١١١ سؤالًا');
    expect(ar.countLabel(1016, 'questions_count'), '١٠١٦ سؤالًا');
  });

  test('the hub pills agree with their numbers', () {
    expect(ar.countLabel(1, 'hub_categories'), 'فئة واحدة');
    expect(ar.countLabel(2, 'hub_categories'), 'فئتان');
    expect(ar.countLabel(6, 'hub_categories'), '٦ فئات');
    expect(ar.countLabel(11, 'hub_categories'), '١١ فئة');
    expect(ar.countLabel(100, 'hub_categories'), '١٠٠ فئة');
    expect(ar.countLabel(1, 'hub_questions'), 'سؤال موثّق واحد');
    expect(ar.countLabel(2, 'hub_questions'), 'سؤالان موثّقان');
    expect(ar.countLabel(3, 'hub_questions'), '٣ أسئلة موثّقة');
    expect(ar.countLabel(11, 'hub_questions'), '١١ سؤالًا موثّقًا');
    expect(ar.countLabel(1016, 'hub_questions'), '١٠١٦ سؤالًا موثّقًا');
  });

  test('English keeps a singular and a plural', () {
    expect(en.countLabel(1, 'questions_count'), '1 question');
    expect(en.countLabel(2, 'questions_count'), '2 questions');
    expect(en.countLabel(11, 'questions_count'), '11 questions');
    expect(en.countLabel(1, 'hub_categories'), '1 category');
    expect(en.countLabel(6, 'hub_categories'), '6 categories');
  });

  test('no counted label leaves a bare number next to a noun', () {
    for (final n in [0, 1, 2, 3, 10, 11, 99, 100, 101, 103, 1016]) {
      for (final key in [
        'questions_count',
        'hub_categories',
        'hub_questions',
      ]) {
        final label = ar.countLabel(n, key);
        expect(label.trim(), isNotEmpty, reason: '$key at $n');
        expect(label.contains('{n}'), isFalse, reason: '$key at $n');
      }
    }
  });
}
