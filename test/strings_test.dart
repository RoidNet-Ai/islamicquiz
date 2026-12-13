import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';

void main() {
  final table = S.debugTable;

  test(
    'every locale covers exactly the English key set (no silent fallback)',
    () {
      expect(table['en'], isNotEmpty, reason: 'the English table is the subject of this test');
      expect(table.length, greaterThan(1),
          reason: 'parity needs at least two locales, or the loop below compares nothing');
      final enKeys = table['en']!.keys.toSet();
      for (final code in table.keys) {
        final keys = table[code]!.keys.toSet();
        expect(keys.difference(enKeys), isEmpty, reason: 'extra in $code');
        expect(enKeys.difference(keys), isEmpty, reason: 'missing in $code');
      }
    },
  );

  test('no empty values in any locale', () {
    for (final e in table.entries) {
      for (final kv in e.value.entries) {
        expect(kv.value.trim(), isNotEmpty, reason: '${e.key}:${kv.key}');
      }
    }
  });
}
