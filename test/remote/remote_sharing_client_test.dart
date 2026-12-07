import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wyrm/data/remote/remote_sharing_client.dart';

void main() {
  final endpoint = Uri.parse('http://192.168.1.50:8080');

  test('authenticate posts the password and returns the token', () async {
    late http.Request captured;
    final client = RemoteSharingClient(
      endpoint: endpoint,
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({'token': 'abc123', 'has_permission': true}),
          200,
        );
      }),
    );

    final session = await client.authenticate('swordfish');

    expect(captured.url.path, '/api/sharing/auth');
    expect(jsonDecode(captured.body), {'password': 'swordfish'});
    expect(session.token, 'abc123');
    expect(session.hasPermission, isTrue);
  });

  test('authenticate surfaces the desk error on a wrong password', () async {
    final client = RemoteSharingClient(
      endpoint: endpoint,
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({'error': 'Invalid sharing password.'}),
          401,
        ),
      ),
    );

    await expectLater(
      client.authenticate('nope'),
      throwsA(
        isA<RemoteSharingException>().having(
          (failure) => failure.message,
          'message',
          'Invalid sharing password.',
        ),
      ),
    );
  });

  test('list sends the token and parses entries', () async {
    late http.Request captured;
    final client = RemoteSharingClient(
      endpoint: endpoint,
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'path': 'Photos',
            'total_bytes': 12,
            'entries': [
              {
                'name': 'a.png',
                'relative_path': 'Photos/a.png',
                'is_directory': false,
                'size_bytes': 12,
                'modified_at_utc': '2026-01-02T03:04:05.000Z',
                'mime_type': 'image/png',
              },
            ],
          }),
          200,
        );
      }),
    );

    final page = await client.list(token: 'abc123', path: 'Photos');

    expect(captured.headers['X-Sharing-Token'], 'abc123');
    expect(captured.url.queryParameters['sort'], 'name');
    expect(page.path, 'Photos');
    expect(page.totalBytes, 12);
    expect(page.entries.single.name, 'a.png');
    expect(page.entries.single.isDirectory, isFalse);
  });

  test('list marks a rejected session as unauthorized', () async {
    final client = RemoteSharingClient(
      endpoint: endpoint,
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({'error': 'Authentication required.'}),
          401,
        ),
      ),
    );

    await expectLater(
      client.list(token: 'stale'),
      throwsA(
        isA<RemoteSharingException>().having(
          (failure) => failure.unauthorized,
          'unauthorized',
          isTrue,
        ),
      ),
    );
  });

  test('delete posts the relative path with the token header', () async {
    late http.Request captured;
    final client = RemoteSharingClient(
      endpoint: endpoint,
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response('{"success": true}', 200);
      }),
    );

    await client.delete(token: 'abc123', path: 'Photos/a.png');

    expect(captured.url.path, '/api/sharing/delete');
    expect(captured.headers['X-Sharing-Token'], 'abc123');
    expect(jsonDecode(captured.body), {'path': 'Photos/a.png'});
  });

  test('upload sends the encoded name and raw bytes', () async {
    late http.Request captured;
    final client = RemoteSharingClient(
      endpoint: endpoint,
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response('{"success": true}', 201);
      }),
    );

    await client.upload(
      token: 'abc123',
      path: 'Photos',
      name: 'héllo world.txt',
      bytes: Uint8List.fromList(utf8.encode('hi')),
    );

    expect(captured.url.path, '/api/sharing/upload');
    expect(captured.url.queryParameters['path'], 'Photos');
    expect(
      captured.headers['X-File-Name'],
      Uri.encodeComponent('héllo world.txt'),
    );
    expect(captured.bodyBytes, utf8.encode('hi'));
  });

  test('restoreBackup posts the document with the token header', () async {
    late http.Request captured;
    final client = RemoteSharingClient(
      endpoint: endpoint,
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response('{"status": "ok"}', 200);
      }),
    );

    await client.restoreBackup('{"tasks": []}', token: 'abc123');

    expect(captured.url.path, '/api/backup/import');
    expect(captured.headers['X-Sharing-Token'], 'abc123');
    expect(captured.body, '{"tasks": []}');
  });

  test('downloadUri carries the path and token', () {
    final uri = RemoteSharingClient.downloadUri(
      endpoint,
      'Photos/a b.png',
      token: 'abc123',
    );

    expect(uri.path, '/api/sharing/download');
    expect(uri.queryParameters, {
      'path': 'Photos/a b.png',
      'token': 'abc123',
    });
  });
}
