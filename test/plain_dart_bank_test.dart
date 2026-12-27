// The question bank is plain Dart on purpose.
//
// tool/export_citation_records.dart compiles lib/core/questions.dart on the
// plain Dart VM, with no Flutter engine under it. That is how the Quran block
// gets checked on every push: the export reads the bank,
// tool/verify_generated_block.py re-derives each item's relation from the
// pinned King Fahd corpus, and the gates workflow fails when one does not hold.
//
// On 21 December an `import 'ads/ad_config.dart'` landed in questions.dart.
// That file imports package:flutter/foundation.dart, which needs dart:ui, which
// does not exist on the plain VM. The export exited 254 before it read a single
// record, so the Quran block went unchecked for five days (21 to 26 December)
// while the step sat red. The block itself was never wrong; the checker was
// dead.
//
// This test closes that door: questions.dart, and every relative file it
// reaches directly or through another relative import, must not import
// package:flutter or dart:ui. The import that broke the export was two files
// away from the tool that died, which is why this walks the graph instead of
// reading one file.
//
// What this does not cover: the content of the block. In particular the gate's
// `member` format is the weakest of its five checks - it only requires the
// keyed verse to be some verse of the named surah, so a wrong but real verse in
// that format passes. Neither this file nor a green gates run is proof that
// every member item keys the right verse.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the question bank stays plain Dart, with no Flutter under it', () {
    final root = Directory.current.path;
    final start = File('$root/lib/core/questions.dart');
    expect(start.existsSync(), isTrue,
        reason: 'the question bank moved; this guard is anchored to it');

    final visited = <String>{};
    final offenders = <String>[];
    final queue = <File>[start];
    while (queue.isNotEmpty) {
      final file = queue.removeLast();
      if (!visited.add(file.absolute.path)) continue;
      final source = file.readAsStringSync();
      for (final uri in _directives(source)) {
        if (uri.startsWith('package:flutter/') || uri == 'dart:ui') {
          offenders.add('${_relative(root, file.path)} reaches $uri');
          continue;
        }
        if (uri.contains(':')) continue; // dart:, package:, and the rest.
        final target = _resolve(file, uri);
        expect(target.existsSync(), isTrue,
            reason: '${_relative(root, file.path)} imports $uri, '
                'which is not there; the graph this guard walks is broken');
        queue.add(target);
      }
    }

    // A walk that reads nothing proves nothing, so it is not allowed to pass.
    expect(visited, contains(start.absolute.path));

    expect(
      offenders,
      isEmpty,
      reason: 'lib/core/questions.dart has to compile on the plain Dart VM: '
          'tool/export_citation_records.dart runs there, and it is what checks '
          'the Quran block against the pinned corpus. The path(s) above pull '
          'Flutter into it, and the export dies with exit 254 before it reads '
          'anything. Keep the bank plain and pass what it needs in from the app '
          '(see how main.dart passes the capture pin to dailyChallenge).',
    );
  });
}

/// The import and export targets in a Dart source file.
List<String> _directives(String source) {
  final pattern = RegExp(
    r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );
  return [for (final m in pattern.allMatches(source)) m.group(1)!];
}

/// The file a relative import in [from] points at.
File _resolve(File from, String uri) {
  final here = Uri.file(from.absolute.path);
  return File(here.resolve(uri).toFilePath());
}

String _relative(String root, String path) {
  final prefix = root.endsWith('/') ? root : '$root/';
  return path.startsWith(prefix) ? path.substring(prefix.length) : path;
}
