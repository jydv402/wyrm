import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:wyrm/server/web_server.dart';

/// Exercises the desk hosting seam against the committed Flutter web bundle.
void main() {
  late ShelfWebServer server;

  setUp(() async {
    server = ShelfWebServer(sections: const []);
    await server.start(port: 0);
  });

  tearDown(() async {
    await server.stop();
  });

  test('GET / serves the compiled Flutter shell', () async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:${server.port}/'),
    );
    expect(response.statusCode, 200);
    expect(response.headers['content-type'], contains('text/html'));
    expect(response.body, contains('flutter_bootstrap.js'));
  });

  test('GET /settings serves the same shell for deep links', () async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:${server.port}/settings'),
    );
    expect(response.statusCode, 200);
    expect(response.headers['content-type'], contains('text/html'));
    expect(response.body, contains('flutter_bootstrap.js'));
  });

  test('GET /flutter_bootstrap.js revalidates and serves JavaScript', () async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:${server.port}/flutter_bootstrap.js'),
    );
    expect(response.statusCode, 200);
    expect(response.headers['content-type'], contains('javascript'));
    expect(response.headers['cache-control'], contains('no-cache'));
  });

  test(
    'hashed entrypoint chunks are served with wasm and immutable caching',
    () async {
      final wasm = Directory('assets/remote_web')
          .listSync()
          .whereType<File>()
          .map((file) => file.uri.pathSegments.last)
          .firstWhere(
            (name) => name.startsWith('main.dart.') && name.endsWith('.wasm'),
          );

      final response = await http.get(
        Uri.parse('http://127.0.0.1:${server.port}/$wasm'),
      );
      expect(response.statusCode, 200);
      expect(response.headers['content-type'], 'application/wasm');
      expect(response.headers['cache-control'], contains('immutable'));
    },
  );

  test('nested font assets are served out of the bundle tree', () async {
    final font = Directory('assets/remote_web')
        .listSync(recursive: true)
        .whereType<File>()
        .firstWhere((file) {
          final path = file.path.replaceAll(r'\', '/');
          return path.contains('/assets/') && path.endsWith('.ttf');
        });
    final relative = font.path
        .split(RegExp(r'[/\\]'))
        .skipWhile((segment) => segment != 'remote_web')
        .skip(1)
        .join('/');

    final response = await http.get(
      Uri.parse('http://127.0.0.1:${server.port}/$relative'),
    );
    expect(response.statusCode, 200);
    expect(response.headers['content-type'], contains('font/ttf'));
  });

  test('unhashed engine files revalidate instead of caching forever', () async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:${server.port}/canvaskit/skwasm.js'),
    );
    expect(response.statusCode, 200);
    expect(response.headers['content-type'], contains('javascript'));
    expect(response.headers['cache-control'], contains('no-cache'));
  });

  test('every bundled remote_web file is declared in pubspec assets', () {
    final declared = File('pubspec.yaml')
        .readAsLinesSync()
        .map((line) => line.trim())
        .where((line) => line.startsWith('- assets/remote_web/'))
        .map((line) => line.substring(2))
        .toSet();

    final undeclared = <String>[];
    for (final entity in Directory(
      'assets/remote_web',
    ).listSync(recursive: true)) {
      if (entity is! File) continue;
      final normalized = entity.path.replaceAll(r'\', '/');
      final relative = normalized.substring(
        normalized.indexOf('assets/remote_web/'),
      );
      final parent = relative.substring(0, relative.lastIndexOf('/') + 1);
      if (!declared.contains(parent)) undeclared.add(relative);
    }

    expect(
      undeclared,
      isEmpty,
      reason:
          'Run `dart run tool/build_remote_web.dart` to refresh pubspec.yaml. '
          'Flutter does not recurse into directory asset entries.',
    );
  });

  test('GET /legacy/ still serves the frozen Vue client', () async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:${server.port}/legacy/'),
    );
    expect(response.statusCode, 200);
    expect(response.body, contains('id="app"'));
  });

  test('unknown API paths stay 404 instead of returning the shell', () async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:${server.port}/api/missing.json'),
    );
    expect(response.statusCode, 404);
  });
}
