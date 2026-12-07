// Fails only when the set of failing tests differs from tool/known_failing_tests.txt.
//
// The migration knowingly started from a red suite. A plain `flutter test` gate
// would stay red and be ignored, so this compares against the recorded baseline
// and reports anything new. Fixed tests are reported so their line can be
// removed from the baseline file.

import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final known = _readKnown();
  final failing = await _runTests();

  final newFailures = failing.difference(known);
  final fixed = known.difference(failing);

  if (fixed.isNotEmpty) {
    stdout.writeln(
      'Fixed since baseline — remove from tool/known_failing_tests.txt:',
    );
    for (final name in fixed.toList()..sort()) {
      stdout.writeln('  $name');
    }
  }

  if (newFailures.isEmpty) {
    stdout.writeln(
      'Baseline holds: ${failing.length} known failure(s), none new.',
    );
    return;
  }

  stderr.writeln('New failing tests (${newFailures.length}):');
  for (final name in newFailures.toList()..sort()) {
    stderr.writeln('  $name');
  }
  exitCode = 1;
}

Set<String> _readKnown() {
  final scriptDir = File.fromUri(Platform.script).parent;
  final file = File('${scriptDir.path}/known_failing_tests.txt');
  if (!file.existsSync()) {
    stderr.writeln('Missing ${file.path}');
    exit(2);
  }
  return {
    for (final line in file.readAsLinesSync())
      if (line.trim().isNotEmpty && !line.trimLeft().startsWith('#'))
        line.trim(),
  };
}

/// Runs the suite once and returns the full name of every failed test.
Future<Set<String>> _runTests() async {
  final Process process;
  try {
    process = await Process.start('flutter', [
      'test',
      '--reporter',
      'json',
    ], runInShell: true);
  } on ProcessException catch (error) {
    stderr.writeln('Could not run `flutter test`: $error');
    exit(2);
  }

  // Drain stderr concurrently or the pipe can fill and deadlock the child.
  final stderrDrained = process.stderr.drain<void>();

  final nameById = <int, String>{};
  final failing = <String>{};
  final lines = process.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter());

  await for (final line in lines) {
    final Object? decoded;
    try {
      decoded = jsonDecode(line);
    } on FormatException {
      continue; // Non-JSON chatter from the tool.
    }
    if (decoded is! Map<String, dynamic>) continue;

    switch (decoded['type']) {
      case 'testStart':
        final test = decoded['test'];
        if (test is Map<String, dynamic>) {
          final id = test['id'];
          final name = test['name'];
          if (id is int && name is String) nameById[id] = name;
        }
        break;
      case 'testDone':
        if (decoded['hidden'] == true) break;
        final result = decoded['result'];
        if (result == 'success' || result == 'skipped') break;
        final id = decoded['testID'];
        final name = id is int ? nameById[id] : null;
        if (name != null) failing.add(name);
        break;
    }
  }

  await stderrDrained;
  await process.exitCode;
  return failing;
}
