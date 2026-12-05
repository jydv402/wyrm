// Walks the import graph from the remote entrypoint and fails if a desk-only
// dependency is reachable. The web remote must compile without `dart:io` and
// without the Android-only plugins, so this gate catches a shared widget that
// accidentally drags the desk graph back in.

import 'dart:io';

/// Entrypoint whose transitive imports define the web remote graph.
const _entryPoint = 'lib/main_remote.dart';

/// Dart libraries that do not exist on the web.
const _bannedDartLibraries = <String>{
  'dart:io',
  'dart:ffi',
  'dart:html',
  'dart:mirrors',
};

/// Packages with no web implementation (or only desk-only platform code).
const _bannedPackages = <String>{
  'flutter_local_notifications',
  'flutter_local_notifications_linux',
  'flutter_local_notifications_windows',
  'flutter_timezone',
  'path_provider',
  'shelf',
  'shelf_router',
  'shelf_web_socket',
};

/// Desk-only files that are reachable without a banned import of their own.
const _bannedWyrmPaths = <String>{
  'package:wyrm/data/app_database.dart',
  'package:wyrm/data/backup_file_service.dart',
  'package:wyrm/data/database_service.dart',
  'package:wyrm/server/',
  'package:wyrm/native/',
  'package:wyrm/routing/app_router.dart',
  'package:wyrm/features/home/',
  'package:wyrm/features/network/network_info.dart',
  'package:wyrm/features/sharing/sharing_service.dart',
  'package:wyrm/features/sharing/sharing_path.dart',
  'package:wyrm/features/sharing/sharing_server_section.dart',
  'package:wyrm/features/update_checker/services/update_checker_service.dart',
};

void main(List<String> args) {
  final entry = args.isEmpty ? _entryPoint : args.first;
  final entryFile = File(entry);
  if (!entryFile.existsSync()) {
    stderr.writeln('Missing entrypoint: $entry');
    exit(2);
  }

  final violations = <String>[];
  final visited = <String>{};
  final queue = <_PendingFile>[_PendingFile(entryFile)];

  while (queue.isNotEmpty) {
    final pending = queue.removeLast();
    final canonical = pending.file.absolute.path;
    if (!visited.add(canonical)) continue;
    if (!pending.file.existsSync()) continue;

    final source = pending.file.readAsStringSync();
    for (final directive in _directives(source)) {
      for (final uri in _selectedUris(directive)) {
        final violation = _violationFor(uri);
        if (violation != null) {
          violations.add('$violation\n    ${pending.file.path}: ${directive.text}');
          continue;
        }
        final resolved = _resolve(uri, pending.file);
        if (resolved != null) {
          queue.add(_PendingFile(resolved));
        }
      }
    }
  }

  if (violations.isEmpty) {
    stdout.writeln(
      'Web graph clean: ${visited.length} Dart file(s) reachable from $entry.',
    );
    return;
  }

  stderr.writeln(
    'Desk-only dependencies reachable from $entry (${violations.length}):',
  );
  for (final violation in violations) {
    stderr.writeln('\n  $violation');
  }
  exit(1);
}

/// Returns the banned dependency [uri] names, or `null` when it is allowed.
String? _violationFor(String uri) {
  if (_bannedDartLibraries.contains(uri)) {
    return 'banned library $uri';
  }
  if (uri.startsWith('package:')) {
    final package = uri.substring('package:'.length).split('/').first;
    if (_bannedPackages.contains(package)) {
      return 'banned package $uri';
    }
    for (final path in _bannedWyrmPaths) {
      if (path.endsWith('/') ? uri.startsWith(path) : uri == path) {
        return 'desk-only path $uri';
      }
    }
  }
  return null;
}

/// Resolves a URI to a local file, or `null` for allowed external packages.
File? _resolve(String uri, File importer) {
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:wyrm/')) {
    final path = uri.substring('package:wyrm/'.length);
    return File('lib/$path');
  }
  if (uri.startsWith('package:')) return null;
  return File.fromUri(importer.absolute.uri.resolve(uri));
}

/// One `import`/`export`/`part` directive with its raw text.
class _Directive {
  final String text;

  const _Directive(this.text);
}

/// Splits source into import/export/part directives, joining continuation lines.
List<_Directive> _directives(String source) {
  final result = <_Directive>[];
  final lines = source.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final trimmed = lines[i].trimLeft();
    if (!(trimmed.startsWith('import ') ||
        trimmed.startsWith('export ') ||
        trimmed.startsWith('part '))) {
      continue;
    }
    if (trimmed.startsWith('part of ')) continue;

    final buffer = StringBuffer(lines[i]);
    var cursor = i;
    while (!buffer.toString().contains(';') && cursor + 1 < lines.length) {
      cursor++;
      buffer.write('\n${lines[cursor]}');
    }
    result.add(_Directive(buffer.toString()));
    i = cursor;
  }
  return result;
}

/// Picks the URIs Dart would follow for a web compile of [directive].
///
/// Conditional branches guarded by `dart.library.io`/`dart.library.ffi` are
/// skipped; branches guarded by `dart.library.js_interop`/`dart.library.html`
/// are taken; otherwise the default URI is used.
List<String> _selectedUris(_Directive directive) {
  final text = directive.text;
  final uriPattern = RegExp(r'''(['"])(.*?)\1''');
  final matches = uriPattern.allMatches(text).toList();
  if (matches.isEmpty) return const [];

  final defaultUri = matches.first.group(2)!;
  final conditionPattern = RegExp(
    r'''if\s*\(\s*(dart\.library\.[a-zA-Z0-9_]+)\s*\)\s*['"]([^'"]+)['"]''',
  );
  final conditional = conditionPattern.allMatches(text).toList();
  if (conditional.isEmpty) return [defaultUri];

  for (final match in conditional) {
    final condition = match.group(1)!;
    if (_isWebCondition(condition)) return [match.group(2)!];
    if (_isNonWebCondition(condition)) continue;
  }
  return [defaultUri];
}

bool _isWebCondition(String condition) {
  return condition == 'dart.library.js_interop' ||
      condition == 'dart.library.js_util' ||
      condition == 'dart.library.html';
}

bool _isNonWebCondition(String condition) {
  return condition == 'dart.library.io' || condition == 'dart.library.ffi';
}

class _PendingFile {
  final File file;

  const _PendingFile(this.file);
}
