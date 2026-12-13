// The King Fahd name list spells a final alif maqsura as ya, which put
// «الشوري» on the source line of an explanation. Names are now checked against
// a canonical list from the Quran.com chapters API. Alef forms are normalised
// because editions differ there; ى and ي never are, because that difference is
// the defect this guard exists for.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _norm(String text) {
  final out = StringBuffer();
  for (final rune in text.trim().runes) {
    final c = String.fromCharCode(rune);
    if (RegExp(r'[\u064B-\u0652\u0670\u0640]').hasMatch(c)) continue;
    out.write('أإآٱ'.contains(c) ? 'ا' : c);
  }
  return out.toString();
}

Map<String, dynamic> _read(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final app = _read('test/fixtures/citations/surah-names.json');
  final canonical = _read('test/fixtures/citations/surah-names-canonical.json');

  test('the canonical list covers all 114 surahs', () {
    expect(canonical.length, 114);
    for (var i = 1; i <= 114; i++) {
      expect(canonical['$i'], isNotNull, reason: 'surah $i missing');
    }
  });

  test('every surah name in the app matches the canonical spelling', () {
    expect(app.length, 114);
    final wrong = <String>[];
    for (var i = 1; i <= 114; i++) {
      final a = app['$i'] as String?;
      final c = canonical['$i'] as String?;
      expect(a, isNotNull, reason: 'app is missing surah $i');
      if (_norm(a!) != _norm(c!)) wrong.add('$i: app «$a» vs canonical «$c»');
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });
}
