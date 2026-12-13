// Locale guard (local gate, no CI): catches template leftovers from other
// apps (wrong branding, CDL/FMCSA wording, dead cat_* keys) and locale key
// drift between the app's own locale maps.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> entriesOf(String text) {
  final out = <String, String>{};
  for (final re in [
    RegExp(r"'([A-Za-z0-9_]+)':\s*'((?:[^'\\]|\\.)*)'"),
    RegExp("'([A-Za-z0-9_]+)':\\s*\"((?:[^\"\\\\]|\\\\.)*)\""),
  ]) {
    for (final m in re.allMatches(text)) {
      out[m.group(1)!] = m.group(2)!;
    }
  }
  return out;
}

Map<String, Map<String, String>> sectionLocales(String path) {
  final text = File(path).readAsStringSync();
  final secRe = RegExp(r'static const _?([a-z]{2})\s*=');
  final matches = secRe.allMatches(text).toList();
  final out = <String, Map<String, String>>{};
  for (var i = 0; i < matches.length; i++) {
    final start = matches[i].end;
    final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
    out[matches[i].group(1)!] = entriesOf(text.substring(start, end));
  }
  return out;
}

Map<String, Map<String, String>> fileLocales(List<String> paths) {
  final out = <String, Map<String, String>>{};
  for (final p in paths) {
    out[p] = entriesOf(File(p).readAsStringSync());
  }
  return out;
}

void main() {
  final locales = <String, Map<String, String>>{};
  locales.addAll(sectionLocales('lib/core/strings.dart'));

  const brands = ['Islamic Quiz', 'أسئلة دينية'];
  const nameKey = 'app_name';

  test('locales exist and every locale has the app name key', () {
    expect(locales.length, greaterThan(1));
    for (final e in locales.entries) {
      final name = e.value[nameKey];
      expect(
        name != null && name.isNotEmpty,
        isTrue,
        reason: '${e.key} missing $nameKey',
      );
    }
  });

  test('primary locale app name carries the app brand', () {
    final name = locales.entries.first.value[nameKey]!;
    expect(brands.any((b) => name.contains(b)), isTrue, reason: name);
  });

  test(
    'no template leftovers: other apps branding, CDL/FMCSA, dead cat_* keys',
    () {
      final forbidden = <String>[
        'CDL',
        'FMCSA',
        'HazMat',
        'Air Brakes',
        'commercial driver',
        'Islamic Quiz',
        'أسئلة دينية',
        'İlmihal',
        'Ilmihal',
        'إلم الحال',
        'Peygamber Kıssaları',
        'Prophet Stories',
        'قصص الأنبياء',
        'Turkish Baby Names',
        'Bebek İsimleri',
        'أسماء أطفال تركية',
        'Arabic Baby Names',
        'Nama Bayi',
        'Prénoms arabes',
        'Dream Interpretation',
        'تفسير الأحلام',
        'RRB NTPC',
        'CTET',
        'Learn Hindi',
        'تعلّم الهندية',
      ]..removeWhere((t) => brands.any((b) => b.contains(t) || t.contains(b)));
      expect(locales, isNotEmpty, reason: 'the locale tables are the subject of this test');
      expect(forbidden, isNotEmpty,
          reason: 'every forbidden term was removed as this app own brand, so nothing is checked');
      for (final e in locales.entries) {
        expect(
          e.value.keys.any((k) => k.startsWith('cat_')),
          isFalse,
          reason: '${e.key} has dead cat_* keys',
        );
        for (final kv in e.value.entries) {
          for (final f in forbidden) {
            expect(
              kv.value.contains(f),
              isFalse,
              reason: '${e.key}.${kv.key} contains "$f"',
            );
          }
        }
      }
    },
  );

  test('locale key parity (no untranslated drift)', () {
    expect(locales.length, greaterThan(1),
        reason: 'parity needs at least two locales, or the loop below compares nothing');
    final base = locales.entries.first;
    for (final e in locales.entries.skip(1)) {
      final missing = base.value.keys.toSet().difference(e.value.keys.toSet());
      final extra = e.value.keys.toSet().difference(base.value.keys.toSet());
      expect(missing, isEmpty, reason: '${e.key} missing keys: $missing');
      expect(extra, isEmpty, reason: '${e.key} extra keys: $extra');
    }
  });
}
