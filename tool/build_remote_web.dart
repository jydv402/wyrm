import 'dart:io';

/// Builds the Flutter web remote, trims assets the remote never renders, and
/// syncs the result into `assets/remote_web/` so the desk APK can host it
/// offline over the LAN.
///
/// Usage:
///   dart run tool/build_remote_web.dart              # build, trim, sync
///   dart run tool/build_remote_web.dart --skip-build # trim + sync an existing build/web
Future<void> main(List<String> args) async {
  final skipBuild = args.contains('--skip-build');
  if (!skipBuild) {
    final process = await Process.start(
      'flutter',
      const [
        'build',
        'web',
        '--wasm',
        '--web-content-hash',
        '--pwa-strategy=none',
        '--no-web-resources-cdn',
        '--target',
        'lib/main_remote.dart',
      ],
      runInShell: true,
      mode: ProcessStartMode.inheritStdio,
    );
    final exitCode = await process.exitCode;
    if (exitCode != 0) {
      stderr.writeln('flutter build web failed ($exitCode).');
      exit(exitCode);
    }
  }

  final buildRoot = Directory('build/web');
  if (!buildRoot.existsSync()) {
    stderr.writeln('build/web is missing. Run without --skip-build first.');
    exit(1);
  }

  _trim(buildRoot);
  _sync(buildRoot, Directory('assets/remote_web'));
  _report(Directory('assets/remote_web'));
}

/// Removes files the remote never asks for, keeping the APK bundle small.
void _trim(Directory root) {
  // The remote renders no clock/task card photography and never shows the Vue
  // client as a Flutter asset: the legacy Vue app is served straight from
  // `assets/web/`.
  _deleteTree(root, 'assets/assets/card_bg');
  _deleteTree(root, 'assets/assets/web');
  _deleteTree(root, 'assets/assets/remote_web');

  // CanvasKit variants that this build configuration never selects.
  _deleteTree(root, 'canvaskit/webparagraph');
  _deleteTree(root, 'canvaskit/chromium');
  _deleteFile(root, 'canvaskit/wimp.js');
  _deleteFile(root, 'canvaskit/wimp.wasm');
  _deleteFile(root, 'canvaskit/wimp.js.symbols');

  // Debug symbols, source maps and service-worker artifacts.
  _deleteFile(root, 'flutter.js.map');
  _deleteFile(root, '.last_build_id');
  _deleteFile(root, 'flutter_service_worker.js');
  _deleteFile(root, 'precache_manifest.json');
  _deleteWhere(
    root,
    (file) => file.path.endsWith('.symbols') || file.path.endsWith('.map'),
  );

  // No shared widget uses the italic face; its variable font is ~5 MB.
  final fontRoot = Directory('${root.path}/assets/assets/fonts');
  if (fontRoot.existsSync()) {
    for (final entity in fontRoot.listSync(recursive: true)) {
      if (entity is File && entity.path.contains('Italic')) {
        entity.deleteSync();
      }
    }
  }
}

/// Mirrors `source` into `destination`, preserving the tracked README.
void _sync(Directory source, Directory destination) {
  destination.createSync(recursive: true);
  final readme = File('${destination.path}/README.md');
  final readmeContents = readme.existsSync() ? readme.readAsStringSync() : null;

  for (final entity in destination.listSync()) {
    entity.deleteSync(recursive: true);
  }

  for (final entity in source.listSync(recursive: true)) {
    if (entity is! File) continue;
    final relative = entity.path.substring(source.path.length + 1);
    final target = File('${destination.path}/$relative');
    target.parent.createSync(recursive: true);
    entity.copySync(target.path);
  }

  if (readmeContents != null) readme.writeAsStringSync(readmeContents);
}

void _deleteFile(Directory root, String relative) {
  final file = File('${root.path}/$relative');
  if (file.existsSync()) file.deleteSync();
}

void _deleteTree(Directory root, String relative) {
  final directory = Directory('${root.path}/$relative');
  if (directory.existsSync()) directory.deleteSync(recursive: true);
}

void _deleteWhere(Directory root, bool Function(File) test) {
  for (final entity in root.listSync(recursive: true)) {
    if (entity is File && test(entity)) entity.deleteSync();
  }
}

void _report(Directory directory) {
  var bytes = 0;
  var files = 0;
  for (final entity in directory.listSync(recursive: true)) {
    if (entity is File) {
      files += 1;
      bytes += entity.lengthSync();
    }
  }
  final mb = (bytes / (1024 * 1024)).toStringAsFixed(2);
  stdout.writeln(
    'Remote web bundle: $files files, $mb MB in ${directory.path}',
  );
}
