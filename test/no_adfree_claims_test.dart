import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Guard: Pro must never be marketed as removing ads. Claims like "no ads",
// "ad-free" or "remove ads" are forbidden in strings, store text, fastlane
// metadata and the README. Describe Pro with neutral wording such as
// "supports ongoing development".
void main() {
  test('no ad-free claims in strings, store text, metadata or README', () {
    final patterns = <RegExp>[
      RegExp(r'remove ads', caseSensitive: false),
      RegExp(r'\bad[- ]free\b', caseSensitive: false),
      RegExp(r'\bno ads\b', caseSensitive: false),
      RegExp(r'without ads', caseSensitive: false),
      RegExp(r'hide the banner', caseSensitive: false),
      RegExp(r'sin anuncios', caseSensitive: false),
      RegExp(r'eliminar? los anuncios', caseSensitive: false),
      RegExp(r'reklamları kaldır', caseSensitive: false),
      RegExp(r'reklamsız', caseSensitive: false),
      RegExp(r'تزيل الإعلانات'),
      RegExp(r'يزيل الإعلانات'),
      RegExp(r'أزل الإعلانات'),
      RegExp(r'بدون إعلانات'),
      RegExp(r'विज्ञापन हटा'),
    ];
    final files = <File>[];
    void collect(String path, bool Function(String) ok) {
      final dir = Directory(path);
      if (!dir.existsSync()) return;
      for (final e in dir.listSync(recursive: true)) {
        if (e is File && ok(e.path)) files.add(e);
      }
    }

    expect(
      Directory('lib').existsSync(),
      isTrue,
      reason: 'the copy scan must have lib/ to read',
    );
    collect('lib', (p) => p.endsWith('.dart'));
    collect('store', (p) => p.endsWith('.txt') || p.endsWith('.md'));
    collect('fastlane', (p) => p.endsWith('.txt'));
    if (File('README.md').existsSync()) files.add(File('README.md'));
    // Scanning nothing is not the same as scanning and finding nothing.
    expect(
      files.length,
      greaterThan(10),
      reason: 'scanned ${files.length} files',
    );

    final hits = <String>[];
    for (final f in files) {
      final text = f.readAsStringSync();
      for (final p in patterns) {
        if (p.hasMatch(text)) hits.add('${f.path}: ${p.pattern}');
      }
    }
    expect(hits, isEmpty, reason: 'ad-free claims found:\n${hits.join('\n')}');
  });
}
