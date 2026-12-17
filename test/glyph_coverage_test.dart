import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Every character the app ships has to be drawn by a face the app carries.
///
/// The app names Almarai for Arabic and Noto Sans for English, with the other as
/// the fallback (lib/main.dart). A character in neither face is a hollow box on
/// a device whose own fonts lack it, so this reads the cmap table of every
/// shipped face and fails on any character in the shipped strings that no face
/// carries.
///
/// The strings come from the Dart sources, not from ARB files: this app has no
/// ARB, its copy lives in lib/ (the interface table in lib/core/strings.dart,
/// the guide, the English renderings) and its content lives in the question
/// bank, which is where the Quran text and its diacritics are. Reading the
/// literals out of every file under lib/ covers both, and the scanner skips
/// comments so a comment can neither fail this test nor make it pass.
class _Font {
  _Font(this.path) {
    _read(File(path).readAsBytesSync());
  }

  final String path;
  final Set<int> codePoints = <int>{};

  int _u16(ByteData d, int o) => d.getUint16(o, Endian.big);
  int _u32(ByteData d, int o) => d.getUint32(o, Endian.big);

  void _read(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    final tables = <String, int>{};
    final count = _u16(d, 4);
    for (var i = 0; i < count; i++) {
      final rec = 12 + i * 16;
      final tag = String.fromCharCodes(bytes.sublist(rec, rec + 4));
      tables[tag] = _u32(d, rec + 8);
    }
    final cmap = tables['cmap'];
    expect(cmap, isNotNull, reason: '$path has no cmap table');
    final subtables = _u16(d, cmap! + 2);
    for (var i = 0; i < subtables; i++) {
      final rec = cmap + 4 + i * 8;
      final sub = cmap + _u32(d, rec + 4);
      switch (_u16(d, sub)) {
        case 4:
          // A segment's range is not the same as coverage: a code inside
          // start..end can still map to glyph 0, which is the empty box this
          // test exists to catch. So the glyph index is resolved the way the
          // format says, and a code only counts when that index is not 0.
          final segX2 = _u16(d, sub + 6);
          final segs = segX2 ~/ 2;
          final endBase = sub + 14;
          final startBase = endBase + segX2 + 2;
          final deltaBase = startBase + segX2;
          final rangeBase = deltaBase + segX2;
          for (var s = 0; s < segs; s++) {
            final start = _u16(d, startBase + s * 2);
            final end = _u16(d, endBase + s * 2);
            if (start == 0xFFFF) continue;
            final delta = d.getInt16(deltaBase + s * 2, Endian.big);
            final rangeOffset = _u16(d, rangeBase + s * 2);
            for (var c = start; c <= end; c++) {
              var glyph = rangeOffset == 0
                  ? (c + delta) & 0xFFFF
                  : _u16(d, rangeBase + s * 2 + rangeOffset + (c - start) * 2);
              if (rangeOffset != 0 && glyph != 0) {
                glyph = (glyph + delta) & 0xFFFF;
              }
              if (glyph != 0) codePoints.add(c);
            }
          }
        case 12:
          final groups = _u32(d, sub + 12);
          for (var g = 0; g < groups; g++) {
            final go = sub + 16 + g * 12;
            final start = _u32(d, go);
            final end = _u32(d, go + 4);
            for (var c = start; c <= end; c++) {
              codePoints.add(c);
            }
          }
      }
    }
    expect(codePoints, isNotEmpty, reason: '$path has an empty cmap');
  }
}

bool _isIdent(int c) =>
    c == 0x5F ||
    c == 0x24 ||
    (c >= 0x30 && c <= 0x39) ||
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A);

/// The string literals a Dart source ships, with comments and interpolations
/// left out. An interpolation is code, not text: what it evaluates to is another
/// literal elsewhere in the same file, which this scan reads on its own.
List<String> _literals(String s) {
  final out = <String>[];
  var i = 0;
  final n = s.length;
  while (i < n) {
    final c = s[i];
    if (c == '/' && i + 1 < n && s[i + 1] == '/') {
      final j = s.indexOf('\n', i);
      i = j < 0 ? n : j;
      continue;
    }
    if (c == '/' && i + 1 < n && s[i + 1] == '*') {
      final j = s.indexOf('*/', i + 2);
      i = j < 0 ? n : j + 2;
      continue;
    }
    final raw = (c == 'r' || c == 'R') &&
        i + 1 < n &&
        (s[i + 1] == "'" || s[i + 1] == '"') &&
        (i == 0 || !_isIdent(s.codeUnitAt(i - 1)));
    if (c == "'" || c == '"' || raw) {
      if (raw) i++;
      final quote = s[i];
      i++;
      final buf = StringBuffer();
      while (i < n) {
        final ch = s[i];
        if (!raw && ch == r'\') {
          i++;
          if (i >= n) break;
          final e = s[i];
          if (e == 'n') {
            buf.write('\n');
            i++;
          } else if (e == 't') {
            buf.write('\t');
            i++;
          } else if (e == 'r') {
            buf.write('\r');
            i++;
          } else if (e == 'u') {
            if (i + 1 < n && s[i + 1] == '{') {
              final j = s.indexOf('}', i + 2);
              buf.writeCharCode(int.parse(s.substring(i + 2, j), radix: 16));
              i = j + 1;
            } else {
              buf.writeCharCode(
                  int.parse(s.substring(i + 1, i + 5), radix: 16));
              i += 5;
            }
          } else if (e == 'x') {
            buf.writeCharCode(int.parse(s.substring(i + 1, i + 3), radix: 16));
            i += 3;
          } else {
            buf.write(e);
            i++;
          }
          continue;
        }
        if (ch == quote) {
          i++;
          break;
        }
        if (!raw && ch == r'$') {
          i++;
          if (i < n && s[i] == '{') {
            var depth = 0;
            while (i < n) {
              final d = s[i];
              if (d == "'" || d == '"') {
                final q = d;
                i++;
                while (i < n && s[i] != q) {
                  if (s[i] == r'\') i++;
                  i++;
                }
                i++;
                continue;
              }
              if (d == '{') depth++;
              if (d == '}') {
                depth--;
                i++;
                if (depth == 0) break;
                continue;
              }
              i++;
            }
          } else {
            while (i < n && _isIdent(s.codeUnitAt(i))) {
              i++;
            }
          }
          continue;
        }
        buf.write(ch);
        i++;
      }
      out.add(buf.toString());
      continue;
    }
    i++;
  }
  return out;
}

void main() {
  test('every shipped character is carried by a face the app ships', () {
    const faces = [
      'assets/fonts/almarai/Almarai-Light.ttf',
      'assets/fonts/almarai/Almarai-Regular.ttf',
      'assets/fonts/almarai/Almarai-Bold.ttf',
      'assets/fonts/almarai/Almarai-ExtraBold.ttf',
      'assets/fonts/NotoSans-Regular.ttf',
    ];
    final covered = <int>{};
    for (final face in faces) {
      covered.addAll(_Font(face).codePoints);
    }

    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(files.length, greaterThanOrEqualTo(10),
        reason: 'only ${files.length} Dart files were read, which is too few to '
            'be the app, so a pass here would mean nothing');

    var strings = 0;
    var characters = 0;
    var withDiacritics = 0;
    final missing = <String>[];
    for (final file in files) {
      for (final value in _literals(file.readAsStringSync())) {
        if (value.isEmpty) continue;
        strings++;
        characters += value.length;
        if (value.runes.any((r) => r >= 0x064B && r <= 0x0652)) withDiacritics++;
        for (final rune in value.runes) {
          // A newline or a tab is not a glyph: the app emits them on purpose
          // and no face carries them. Everything else has to be drawable.
          if (rune < 0x20 || (rune >= 0x7F && rune < 0xA0)) continue;
          if (!covered.contains(rune)) {
            missing.add('U+${rune.toRadixString(16).toUpperCase().padLeft(4, '0')} '
                '(${String.fromCharCode(rune)}) in ${file.path}: '
                '"${value.length > 40 ? '${value.substring(0, 40)}...' : value}"');
          }
        }
      }
    }

    expect(strings, greaterThan(5000),
        reason: 'only $strings strings were read, which is too few to be the '
            'shipped copy, so a pass here would mean nothing');
    expect(characters, greaterThan(100000),
        reason: 'only $characters characters were read');
    expect(withDiacritics, greaterThan(500),
        reason: 'only $withDiacritics strings carry harakat, so the Quran text '
            'was not among the strings read and this test proved nothing about '
            'the characters most likely to draw as a box');
    expect(covered.length, greaterThan(3000),
        reason: 'the five faces together carry only ${covered.length} code '
            'points, which is too few to be a read of the real tables');
    expect(
      missing.toSet(),
      isEmpty,
      reason: 'these characters are in the shipped strings and in no face the '
          'app carries, so on a device without a font of its own they draw as '
          'hollow boxes:\n${missing.toSet().join('\n')}',
    );
  });

  test('the check can fail: a face does not carry what it does not have', () {
    // Without these, a parser that read nothing and reported nothing looks
    // exactly like a pass. Both directions, so an empty read cannot satisfy the
    // negatives either: Noto Sans has no Arabic and Almarai has no emoji, and
    // Almarai does draw Arabic while Noto does draw Latin.
    final almarai = _Font('assets/fonts/almarai/Almarai-Regular.ttf').codePoints;
    final noto = _Font('assets/fonts/NotoSans-Regular.ttf').codePoints;
    expect(noto.contains(0x627), isFalse,
        reason: 'Noto Sans has no Arabic; if this holds the parser is reading '
            'the cmap and the test above proves something');
    expect(almarai.contains(0x1F600), isFalse, reason: 'no emoji in Almarai');
    expect(almarai.contains(0x627), isTrue,
        reason: 'Almarai draws Arabic; an empty read would fail here');
    expect(noto.contains(0x41), isTrue,
        reason: 'Noto Sans draws Latin; an empty read would fail here');
  });

}
