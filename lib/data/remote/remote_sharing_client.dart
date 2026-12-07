import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:wyrm/features/sharing/sharing_entry.dart';

/// One authenticated directory listing from the desk.
class RemoteSharingPage {
  /// Folder path relative to the desk's sharing root (`''` at the root).
  final String path;

  /// Entries in [path], already sorted by the desk.
  final List<SharedFileEntry> entries;

  /// Sum of every file size in this folder.
  final int totalBytes;

  /// Creates a [RemoteSharingPage].
  const RemoteSharingPage({
    required this.path,
    required this.entries,
    required this.totalBytes,
  });
}

/// Result of unlocking the desk's file sharing with its password.
class RemoteSharingSession {
  /// Bearer token sent as `X-Sharing-Token` on later requests.
  final String token;

  /// Whether the desk currently holds All Files Access.
  final bool hasPermission;

  /// Creates a [RemoteSharingSession].
  const RemoteSharingSession({
    required this.token,
    required this.hasPermission,
  });
}

/// A failure returned by the desk's sharing endpoints, safe to show to people.
class RemoteSharingException implements Exception {
  /// Human-readable reason.
  final String message;

  /// Whether the session token was rejected and must be discarded.
  final bool unauthorized;

  /// Creates a [RemoteSharingException].
  const RemoteSharingException(this.message, {this.unauthorized = false});

  @override
  String toString() => message;
}

/// REST client for the desk's LAN file sharing and backup endpoints.
///
/// The live WebSocket only carries dashboard state; file transfer is plain
/// HTTP with a sharing token, exactly like the legacy web remote.
class RemoteSharingClient {
  /// Desk origin, e.g. `http://192.168.1.50:8080`.
  final Uri endpoint;

  /// Creates a client for [endpoint], optionally reusing [httpClient].
  RemoteSharingClient({required this.endpoint, http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;

  /// Releases the underlying HTTP client.
  void close() => _http.close();

  /// URL a browser or download manager can fetch [relativePath] from.
  static Uri downloadUri(
    Uri endpoint,
    String relativePath, {
    required String token,
    bool inline = false,
  }) {
    return endpoint.replace(
      path: '/api/sharing/download',
      queryParameters: {
        'path': relativePath,
        'token': token,
        if (inline) 'inline': '1',
      },
    );
  }

  /// Exchanges [password] for a session token.
  Future<RemoteSharingSession> authenticate(String password) async {
    final response = await _http.post(
      _uri('/api/sharing/auth'),
      body: jsonEncode({'password': password}),
      headers: const {'Content-Type': 'application/json'},
    );
    final body = _decodeBody(response);
    if (response.statusCode != 200) {
      throw RemoteSharingException(
        _errorMessage(body, 'Invalid sharing password.'),
      );
    }
    final token = body['token'] as String? ?? '';
    if (token.isEmpty) {
      throw const RemoteSharingException('The desk sent no sharing token.');
    }
    return RemoteSharingSession(
      token: token,
      hasPermission: body['has_permission'] as bool? ?? false,
    );
  }

  /// Lists [path] inside the sharing root.
  Future<RemoteSharingPage> list({
    required String token,
    String path = '',
    String sort = 'name',
    bool ascending = true,
  }) async {
    final response = await _http.get(
      _uri(
        '/api/sharing/files',
        queryParameters: {
          'path': path,
          'sort': sort,
          'asc': '$ascending',
        },
      ),
      headers: {'X-Sharing-Token': token},
    );
    final body = _decodeBody(response);
    _throwWhenFailed(response, body, 'Could not load that folder.');
    final rawEntries = body['entries'];
    return RemoteSharingPage(
      path: body['path'] as String? ?? '',
      entries: rawEntries is List
          ? rawEntries
                .whereType<Map>()
                .map(
                  (entry) =>
                      SharedFileEntry.fromJson(Map<String, dynamic>.from(entry)),
                )
                .toList()
          : const <SharedFileEntry>[],
      totalBytes: (body['total_bytes'] as num?)?.toInt() ?? 0,
    );
  }

  /// Creates a folder named [name] inside [path].
  Future<void> createFolder({
    required String token,
    required String path,
    required String name,
  }) {
    return _postAction(
      token,
      '/api/sharing/mkdir',
      {'path': path, 'name': name},
      'Could not create that folder.',
    );
  }

  /// Renames [path] to [newName] in its current folder.
  Future<void> rename({
    required String token,
    required String path,
    required String newName,
  }) {
    return _postAction(
      token,
      '/api/sharing/rename',
      {'path': path, 'new_name': newName},
      'Could not rename that entry.',
    );
  }

  /// Moves [path] into [targetDir].
  Future<void> move({
    required String token,
    required String path,
    required String targetDir,
  }) {
    return _postAction(
      token,
      '/api/sharing/move',
      {'path': path, 'target_dir': targetDir},
      'Could not move that entry.',
    );
  }

  /// Permanently deletes [path].
  Future<void> delete({required String token, required String path}) {
    return _postAction(
      token,
      '/api/sharing/delete',
      {'path': path},
      'Could not delete that entry.',
    );
  }

  /// Uploads [bytes] as [name] into [path].
  Future<void> upload({
    required String token,
    required String path,
    required String name,
    required Uint8List bytes,
  }) async {
    final response = await _http.post(
      _uri('/api/sharing/upload', queryParameters: {'path': path}),
      body: bytes,
      headers: {
        'X-Sharing-Token': token,
        'X-File-Name': Uri.encodeComponent(name),
        'Content-Type': 'application/octet-stream',
      },
    );
    final body = _decodeBody(response);
    _throwWhenFailed(response, body, 'Could not upload $name.');
  }

  /// Replaces the desk's database with [contents].
  Future<void> restoreBackup(String contents, {required String token}) async {
    final response = await _http.post(
      _uri('/api/backup/import'),
      body: contents,
      headers: {
        'X-Sharing-Token': token,
        'Content-Type': 'application/json',
      },
    );
    final body = _decodeBody(response);
    _throwWhenFailed(response, body, 'That backup could not be written.');
  }

  Future<void> _postAction(
    String token,
    String path,
    Map<String, dynamic> payload,
    String fallbackError,
  ) async {
    final response = await _http.post(
      _uri(path),
      body: jsonEncode(payload),
      headers: {
        'X-Sharing-Token': token,
        'Content-Type': 'application/json',
      },
    );
    final body = _decodeBody(response);
    _throwWhenFailed(response, body, fallbackError);
  }

  void _throwWhenFailed(
    http.Response response,
    Map<String, dynamic> body,
    String fallbackError,
  ) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw RemoteSharingException(
      _errorMessage(body, fallbackError),
      unauthorized: response.statusCode == 401,
    );
  }

  Uri _uri(String path, {Map<String, String>? queryParameters}) =>
      endpoint.replace(path: path, queryParameters: queryParameters);

  static Map<String, dynamic> _decodeBody(http.Response response) {
    if (response.body.isEmpty) return const <String, dynamic>{};
    try {
      final decoded = jsonDecode(response.body);
      return decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : const <String, dynamic>{};
    } catch (_) {
      return const <String, dynamic>{};
    }
  }

  static String _errorMessage(
    Map<String, dynamic> body,
    String fallbackError,
  ) {
    final message = body['error'] ?? body['message'];
    if (message is String && message.trim().isNotEmpty) return message;
    return fallbackError;
  }
}
