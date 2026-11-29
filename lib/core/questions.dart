// Question model and aggregation. Content batches in questions1..30.dart.
import 'questions1.dart';
import 'questions2.dart';
import 'questions3.dart';
import 'questions4.dart';
import 'questions5.dart';
import 'questions6.dart';
import 'questions7.dart';
import 'questions8.dart';
import 'questions9.dart';
import 'questions10.dart';
import 'questions11.dart';
import 'questions12.dart';
import 'questions13.dart';
import 'questions14.dart';
import 'questions15.dart';
import 'questions16.dart';
import 'questions17.dart';
import 'questions18.dart';
import 'questions19.dart';
import 'questions20.dart';
import 'questions21.dart';
import 'questions22.dart';
import 'questions23.dart';
import 'questions24.dart';
import 'questions25.dart';
import 'questions26.dart';
import 'questions27.dart';
import 'questions28.dart';
import 'questions29.dart';
import 'questions30.dart';
import 'questions31.dart';
import 'questions32.dart';
import 'questions33.dart';
import 'questions34.dart';
import 'questions35.dart';
import 'questions36.dart';
import 'questions37.dart';
import 'questions38.dart';
import 'questions39.dart';
import 'questions40.dart';
import 'questions41.dart';
import 'questions42.dart';
import 'questions43.dart';
import 'questions44.dart';
import 'questions45.dart';
import 'questions46.dart';
import 'questions47.dart';
import 'questions48.dart';
import 'questions49.dart';
import 'questions50.dart';
import 'questions51.dart';
import 'questions52.dart';

class Q {
  const Q(this.id, this.cat, this.level, this.q, this.options, this.answer,
      this.why);
  final String id;
  final String cat; // anbiya|quran|sira|fiqh|aqida|akhlaq
  final int level; // 1 easy, 2 medium, 3 hard
  final String q;
  final List<String> options;
  final int answer;
  final String why;
}

const allQuestions = <Q>[
  ...batch1, ...batch2, ...batch3,
  ...batch4, ...batch5, ...batch6,
  ...batch7, ...batch8, ...batch9,
  ...batch10, ...batch11, ...batch12,
  ...batch13, ...batch14, ...batch15,
  ...batch16, ...batch17, ...batch18,
  ...batch19, ...batch20, ...batch21,
  ...batch22, ...batch23, ...batch24,
  ...batch25, ...batch26, ...batch27,
  ...batch28, ...batch29, ...batch30, ...batch31, ...batch32, ...batch33, ...batch34, ...batch35, ...batch36, ...batch37, ...batch38, ...batch39, ...batch40, ...batch41, ...batch42,
    ...batch43,
    ...batch44,
    ...batch45,
    ...batch46,
    ...batch47,
    ...batch48,
    ...batch49,
    ...batch50,
    ...batch51,
    ...batch52,
];

const cats = ['anbiya', 'quran', 'sira', 'fiqh', 'aqida', 'akhlaq'];

List<Q> byCat(String cat) => allQuestions.where((q) => q.cat == cat).toList();

List<Q> byCatLevel(String cat, int level) =>
    allQuestions.where((q) => q.cat == cat && q.level == level).toList();

/// Daily challenge: 10 questions rotating by date, mixed across categories.
List<Q> dailyChallenge(DateTime now) {
  final day = now.difference(DateTime(now.year)).inDays;
  final out = <Q>[];
  for (var i = 0; i < 10; i++) {
    out.add(allQuestions[(day * 10 + i) % allQuestions.length]);
  }
  return out;
}
