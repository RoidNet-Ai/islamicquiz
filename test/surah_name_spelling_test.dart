// Surah names in the bank are spelled the way the bank displays them, exactly.
//
// Eight items wrote surah 78 as «النبأ» while the app's own Quran text has it as
// «النبإ» at 78:2, and nothing caught it: the older surah-name test folds alef
// forms on purpose, because editions differ there, and «النبأ» and «النبإ» fold
// to the same string.
//
// The display form is the plain modern spelling - hamza where the word requires
// one, no diacritics, alef maqsura where that is standard - and
// surah-names-canonical.json carries it as «bank», with the King Fahd Madinah
// Mushaf's printed heading beside it as «mushaf_heading» for reference only.
// This guard holds every source line and every option to the «bank» form and
// never folds, so a hamza seat cannot drift again.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';

final _marks = RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06ED\u0640]');
String _norm(String s) => s.replaceAll(_marks, '').trim();

void main() {
  final decoded = jsonDecode(
          File('test/fixtures/citations/surah-names-canonical.json')
              .readAsStringSync()) as Map<String, dynamic>;
  final surahs = decoded['surahs'] as Map<String, dynamic>;
  final bank = <String>[
    for (final v in surahs.values) (v as Map)['bank'] as String,
  ];

  test('the canonical file carries both conventions and says where each is from',
      () {
    expect(surahs.length, 114);
    final sources = decoded['_sources'] as Map<String, dynamic>;
    expect(sources['bank'], isNotEmpty);
    expect(sources['mushaf_heading'], isNotEmpty);
    for (final entry in surahs.entries) {
      final v = entry.value as Map;
      expect(v['bank'], isNotEmpty, reason: 'surah ${entry.key} has no bank form');
      expect(v['mushaf_heading'], isNotEmpty,
          reason: 'surah ${entry.key} has no mushaf heading');
    }
    final differing = <String>{
      for (final entry in surahs.entries)
        if (_norm((entry.value as Map)['bank'] as String) !=
            _norm((entry.value as Map)['mushaf_heading'] as String))
          entry.key,
    };
    final recorded = <String>{
      for (final d in decoded['_differences'] as List)
        (d as Map)['surah'] as String,
    };
    expect(differing, recorded,
        reason: 'the recorded differences no longer match the file');
  });

  test('every surah name in the bank is spelled the display way', () {
    final bankSet = bank.toSet();
    String fold(String s) => _norm(s)
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي');
    final folded = {for (final n in bank) fold(n): n};

    final problems = <String>[];

    // A name is matched as a prefix of what follows «سورة», longest first: in a
    // source line the name is followed by a comma, but in an explanation it is
    // followed by the sentence that uses it, so slicing to the next punctuation
    // would swallow the rest and match nothing.
    final byLength = bank.toList()..sort((a, b) => b.length.compareTo(a.length));

    void checkName(String where, String candidate) {
      var c = _norm(candidate).replaceAll(RegExp(r'^سورة\s+'), '');
      c = c.replaceAll(RegExp(r'[،؛:].*$'), '').trim();
      if (c.isEmpty) return;
      if (bankSet.contains(c)) return;
      final match = folded[fold(c)];
      if (match != null && match != c) {
        problems.add('$where: «$c» should be «$match»');
      }
    }

    /// Whether the text right after «سورة» starts with a bank name, and if so
    /// whether it is spelled exactly that way.
    void checkPrefix(String where, String rest) {
      final text = _norm(rest);
      for (final name in byLength) {
        if (!text.startsWith(name)) continue;
        return; // exact spelling, the common case
      }
      for (final name in byLength) {
        final f = fold(name);
        if (f.length < 3 || !fold(text).startsWith(f)) continue;
        final written = text.substring(0, f.length);
        if (written != name) {
          problems.add('$where: «$written» should be «$name»');
        }
        return;
      }
    }

    // A citation names the surah too: «(سبإ 10)», «سبأ 10», «سبأ: 10». A place
    // name is not a citation - «ملكة سبأ» has no verse number after it - so the
    // number is what tells the two apart, and Sheba stays out of this check.
    final cited = RegExp(r'\s*[:(]?\s*[0-9\u0660-\u0669]+');
    void checkCitation(String where, String text) {
      final t = _norm(text);
      final ft = fold(t);
      for (final name in byLength) {
        if (name.length < 3) continue;
        if (RegExp(RegExp.escape(name) + cited.pattern).hasMatch(t)) {
          return; // exact spelling, the common case
        }
      }
      for (final name in byLength) {
        if (name.length < 3) continue;
        final f = fold(name);
        if (f == name) continue;
        for (final m in RegExp(RegExp.escape(f) + cited.pattern).allMatches(ft)) {
          final written = t.substring(m.start, m.start + f.length);
          if (bankSet.contains(written)) continue;
          problems.add('$where: «$written» should be «$name»');
          return;
        }
      }
    }

    for (final q in allQuestions) {
      checkCitation('${q.id} stem', q.q);
      checkCitation('${q.id} source', q.sourceAr);
      checkCitation('${q.id} explanation', q.why);
      for (final m in RegExp(r'سورة\s+').allMatches(q.sourceAr)) {
        checkPrefix('${q.id} source', q.sourceAr.substring(m.end));
      }
      for (final m in RegExp(r'سورة\s+').allMatches(q.why)) {
        checkPrefix('${q.id} explanation', q.why.substring(m.end));
      }
      for (final o in q.options) {
        checkName('${q.id} option', o);
      }
    }

    expect(problems, isEmpty,
        reason: 'surah names not spelled the display way:\n'
            '${problems.join('\n')}');

    // The denominator: how many citation-shaped positions exist at all. If the
    // shape regex ever stops matching, this collapses and the guard fails
    // instead of passing on an empty scan. A floor rather than an exact count,
    // so adding questions does not mean editing this number, but losing the
    // shape entirely does fail.
    final foldedNames = <String>{for (final n in byLength) fold(n)}.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final citationShape = RegExp(
        '(?:${foldedNames.map(RegExp.escape).join('|')})${cited.pattern}');
    var citationPositions = 0;
    for (final q in allQuestions) {
      for (final t in [q.q, q.sourceAr, q.why]) {
        citationPositions += citationShape.allMatches(fold(t)).length;
      }
    }
    expect(citationPositions, greaterThanOrEqualTo(80),
        reason: 'the citation-shape scan saw only $citationPositions positions, '
            'so it is no longer looking at the citations it used to find');
  });
}
