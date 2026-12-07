import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:wyrm/data/app_database.dart';
import 'package:wyrm/features/network/network_info.dart';
import 'package:wyrm/features/network/network_server_section.dart';
import 'package:wyrm/server/server_responses.dart';
import 'package:wyrm/server/server_section.dart';

/// Embedded Shelf HTTP and WebSocket transport hosting the remote web companion.
///
/// This server is feature-agnostic: it owns the lifecycle, static asset
/// serving, the `/ws` channel, the shared snapshot envelope, and the backup
/// endpoints. Every feature-specific route and WebSocket command lives in a
/// [ServerSection] colocated with its feature (see the `*_server_section.dart`
/// files under `lib/features/` and `lib/config/`).
class ShelfWebServer implements ServerRuntime {
  /// Release default TCP port.
  static const int releasePort = ShelfWebServerDefaults.releasePort;

  /// Debug default TCP port.
  static const int debugPort = ShelfWebServerDefaults.debugPort;

  /// Default TCP port used for hosting the local web remote (8081 for debug, 8080 for release).
  static int get defaultPort => kDebugMode ? debugPort : releasePort;

  /// Feature-owned sections providing routes, WebSocket commands, and snapshot slices.
  final List<ServerSection> sections;

  /// Imports a full database JSON backup payload. Defaults to the shared
  /// AppDatabase importer when not overridden.
  final Future<bool> Function(String jsonString)? onImportDatabase;

  /// Authorizes a backup export/import request, returning `false` to reject it.
  ///
  /// The composition root wires this to the sharing session token so a LAN
  /// client cannot download or replace the whole database without unlocking
  /// sharing first. `null` leaves the endpoints open (tests, embedded use).
  final bool Function(Request request)? authorizeBackup;

  // ---------------------------------------------------------------------------
  // Testing overrides: In-memory string/byte mocks used by headless unit tests.
  // ---------------------------------------------------------------------------
  final String? htmlOverride;
  final String? cssOverride;
  final String? jsOverride;
  final List<int>? faviconOverride;

  HttpServer? _server;
  String _ipAddress = '127.0.0.1';
  final Set<WebSocketChannel> _activeClients = <WebSocketChannel>{};

  ShelfWebServer({
    required this.sections,
    this.onImportDatabase,
    this.authorizeBackup,
    this.htmlOverride,
    this.cssOverride,
    this.jsOverride,
    this.faviconOverride,
  });

  @override
  int? get port => _server?.port;

  @override
  String get ipAddress => _ipAddress;

  /// Starts the embedded HTTP and WebSocket server on the designated TCP port.
  Future<HttpServer> start({int? port}) async {
    final effectivePort = port ?? defaultPort;
    _ipAddress = await NetworkInfo.getLocalIpAddress();
    final router = Router();

    // --- Flutter web remote at `/`; the frozen Vue client at `/legacy/` ---
    router.get('/', _handleRemoteIndex);
    router.get('/index.html', _handleRemoteIndex);
    router.get('/legacy', _handleLegacyIndex);
    router.get('/legacy/', _handleLegacyIndex);
    router.get('/legacy/index.html', _handleLegacyIndex);

    // --- Frozen Vue assets kept at their original root URLs ---
    router.get('/style.css', _handleStyleCss);
    router.get('/app.js', _handleAppJs);
    router.get('/favicon.ico', _handleFavicon);
    router.get('/icon_flat.png', _handleFavicon);
    router.get('/assets/icons/icon_flat.png', _handleFavicon);
    router.get('/assets/web/<file|.*>', _handleStaticAsset);

    // --- Feature-owned REST routes ---
    for (final section in sections) {
      section.registerRoutes(router, this);
    }

    // --- Shared status endpoint (envelope + every section's slice) ---
    router.get(
      '/api/status',
      (Request request) => jsonResponse(_buildStateSnapshot()),
    );

    // --- Backup endpoints (whole-database concern, kept in the transport) ---
    router.get('/api/backup/export', _handleGetBackupExport);
    router.get('/api/backup', _handleGetBackupExport);
    router.post('/api/backup/import', _handlePostBackupImport);

    // --- WebSocket Real-Time Channel ---
    router.get(
      '/ws',
      webSocketHandler((WebSocketChannel webSocket, [String? protocol]) {
        _handleWebSocketConnection(webSocket);
      }),
    );

    // --- Flutter web bundle assets (entrypoints, CanvasKit, fonts, shaders) ---
    router.get(
      '/<file|.*\\.(?:js|mjs|wasm|css|png|svg|json|webmanifest|ico|woff2?|ttf|otf|frag|bin|symbols|map)>',
      _handleRemoteWebAsset,
    );

    // --- SPA fallback so deep links such as `/settings` load the Flutter app ---
    router.get('/<path|.*>', _handleSpaFallback);

    // Wrap the router with Shelf middleware (request logging) and bind the socket.
    final handler = const Pipeline()
        .addMiddleware(logRequests())
        .addHandler(router.call);

    _server = await shelf_io.serve(
      handler,
      InternetAddress.anyIPv4,
      effectivePort,
    );

    return _server!;
  }

  /// Gracefully closes all active WebSocket clients and terminates the HTTP server.
  Future<void> stop() async {
    for (final client in _activeClients.toList()) {
      try {
        await client.sink.close();
      } catch (_) {}
    }
    _activeClients.clear();

    if (_server != null) {
      await _server!.close(force: true);
      _server = null;
    }
  }

  /// Whether the server is currently running.
  bool get isRunning => _server != null;

  /// Number of active WebSocket clients connected to the server.
  int get connectedClientsCount => _activeClients.length;

  // ===========================================================================
  // STATE AGGREGATION & BROADCASTING
  // ===========================================================================

  /// Assembles the complete snapshot dictionary representing the tablet's
  /// live state: the transport envelope plus every section's snapshot slice.
  ///
  /// This single method serves as the single source of truth for:
  /// - Initial WebSocket handshake snapshots (`type: 'snapshot'`)
  /// - Real-time state push notifications (`type: 'state_update'`)
  /// - REST status queries (`GET /api/status`)
  Map<String, dynamic> _buildStateSnapshot({String? type}) {
    return {
      'type': ?type,
      'status': 'online',
      'serverUrl': 'http://$_ipAddress:${port ?? defaultPort}',
      'ipAddress': _ipAddress,
      for (final section in sections) ...?section.snapshot(),
    };
  }

  /// Broadcasts the full current state to all connected WebSocket clients.
  void broadcastState() {
    final payload = jsonEncode(_buildStateSnapshot(type: 'state_update'));

    for (final client in _activeClients.toList()) {
      try {
        client.sink.add(payload);
      } catch (_) {
        _activeClients.remove(client);
      }
    }
  }

  // ===========================================================================
  // WEBSOCKET REAL-TIME CHANNEL
  // ===========================================================================

  /// Manages an incoming WebSocket client connection, dispatching commands to
  /// the feature sections.
  void _handleWebSocketConnection(WebSocketChannel webSocket) {
    _activeClients.add(webSocket);

    // 1. Send immediate snapshot so the client UI hydrates synchronously.
    final initialSnapshot = jsonEncode(_buildStateSnapshot(type: 'snapshot'));
    try {
      webSocket.sink.add(initialSnapshot);
    } catch (_) {}

    // 2. Listen for incoming client action messages.
    webSocket.stream.listen(
      (message) {
        try {
          final data = jsonDecode(message.toString()) as Map<String, dynamic>;

          if (data['type'] == 'ping') {
            final timestamp =
                data['timestamp'] ?? DateTime.now().millisecondsSinceEpoch;
            webSocket.sink.add(
              jsonEncode({'type': 'pong', 'timestamp': timestamp}),
            );
            return;
          }

          for (final section in sections) {
            if (section.handleMessage(data, this)) break;
          }
        } catch (_) {}
      },
      onDone: () => _activeClients.remove(webSocket),
      onError: (_) => _activeClients.remove(webSocket),
      cancelOnError: true,
    );
  }

  // ===========================================================================
  // BACKUP ENDPOINTS
  // ===========================================================================

  /// Returns a 401 response when [authorizeBackup] rejects [request], else null.
  Response? _guardBackup(Request request) {
    final authorize = authorizeBackup;
    if (authorize == null || authorize(request)) return null;
    return jsonError(
      'Sharing authentication required for backups.',
      statusCode: 401,
    );
  }

  /// Exports the entire database document as a downloadable JSON file attachment.
  Future<Response> _handleGetBackupExport(Request request) async {
    final denied = _guardBackup(request);
    if (denied != null) return denied;
    try {
      final jsonString = await AppDatabase.exportDatabaseJson();
      return Response.ok(
        jsonString,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Content-Disposition':
              'attachment; filename="${AppDatabase.backupFileName}"',
          'Cache-Control': 'no-cache, no-store, must-revalidate',
        },
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'error': 'Failed to export database backup: $e'}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  /// Imports and validates a full database JSON backup payload.
  Future<Response> _handlePostBackupImport(Request request) async {
    final denied = _guardBackup(request);
    if (denied != null) return denied;
    try {
      final body = await request.readAsString();
      if (body.trim().isEmpty) {
        return Response.badRequest(
          body: jsonEncode({'error': 'Backup payload cannot be empty'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final success = onImportDatabase != null
          ? await onImportDatabase!(body)
          : await AppDatabase.importDatabaseJson(body);

      if (!success) {
        return Response.badRequest(
          body: jsonEncode({
            'error': 'Invalid or corrupted database backup JSON',
          }),
          headers: {'Content-Type': 'application/json'},
        );
      }

      // Broadcast fresh state update to all connected WebSocket clients.
      broadcastState();

      return Response.ok(
        jsonEncode({
          'status': 'ok',
          'message': 'Database backup imported successfully',
        }),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'error': 'Failed to import database backup: $e'}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // ===========================================================================
  // STATIC ASSET SERVING
  // ===========================================================================

  /// Resolves asset binary data from local disk first (for live updates during development),
  /// falling back to Flutter's compiled [rootBundle] in release or production APK builds.
  Future<Uint8List?> _loadAssetBytes(String assetPath) async {
    final file = File(assetPath);
    if (await file.exists()) {
      return file.readAsBytes();
    }
    try {
      final data = await rootBundle.load(assetPath);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null;
    }
  }

  /// Serves the compiled Flutter web remote at the app root.
  ///
  /// Falls back to the frozen Vue client when the bundle has not been built, so
  /// a development checkout still has a working remote.
  Future<Response> _handleRemoteIndex(Request request) async {
    if (htmlOverride != null) {
      return Response.ok(
        htmlOverride!,
        headers: _remoteAssetHeaders(
          'text/html; charset=utf-8',
          immutable: false,
        ),
      );
    }
    final bytes = await _loadRemoteWebAsset('index.html');
    if (bytes != null) {
      return Response.ok(
        bytes,
        headers: _remoteAssetHeaders(
          'text/html; charset=utf-8',
          immutable: false,
        ),
      );
    }
    return _handleLegacyIndex(request);
  }

  /// Serves the frozen Vue remote entry document under `/legacy/`.
  Future<Response> _handleLegacyIndex(Request request) async {
    final bytes = await _loadAssetBytes('assets/web/index.html');
    if (bytes != null) {
      return Response.ok(
        bytes,
        headers: _assetHeaders('text/html; charset=utf-8', isDynamic: true),
      );
    }
    return Response.ok(
      '<!DOCTYPE html><html><body><h1>WYRM Desk Server Running</h1></body></html>',
      headers: {'Content-Type': 'text/html; charset=utf-8'},
    );
  }

  /// Serves a file from the compiled Flutter web bundle in `assets/remote_web/`,
  /// falling back to the frozen Vue assets for legacy root URLs.
  Future<Response> _handleRemoteWebAsset(Request request) async {
    final path = request.url.path;
    final bytes =
        await _loadRemoteWebAsset(path) ??
        await _loadAssetBytes('assets/web/$path');
    if (bytes == null) return Response.notFound('Asset not found: $path');
    return Response.ok(
      bytes,
      headers: _remoteAssetHeaders(
        _getMimeType(path),
        immutable: _isContentHashed(path),
      ),
    );
  }

  /// Returns the Flutter app shell for client-side routes (deep links, refresh)
  /// while leaving API and unknown asset namespaces as real 404s.
  Future<Response> _handleSpaFallback(Request request) async {
    final path = request.url.path;
    if (path.startsWith('api/') ||
        path == 'ws' ||
        path.startsWith('ws/') ||
        path.startsWith('assets/')) {
      return Response.notFound('Not found: /$path');
    }
    return _handleRemoteIndex(request);
  }

  /// Loads a path inside the compiled Flutter web bundle.
  Future<Uint8List?> _loadRemoteWebAsset(String path) {
    final normalized = path.startsWith('/') ? path.substring(1) : path;
    if (normalized.isEmpty || normalized.contains('..')) {
      return Future.value(null);
    }
    return _loadAssetBytes('assets/remote_web/$normalized');
  }

  /// Serves the modular CSS stylesheet.
  Future<Response> _handleStyleCss(Request request) async {
    if (cssOverride != null) {
      return Response.ok(
        cssOverride!,
        headers: _assetHeaders('text/css; charset=utf-8', isDynamic: true),
      );
    }
    final bytes = await _loadAssetBytes('assets/web/style.css');
    if (bytes != null) {
      return Response.ok(
        bytes,
        headers: _assetHeaders('text/css; charset=utf-8', isDynamic: true),
      );
    }
    return Response.notFound('/* CSS asset not found */');
  }

  /// Serves the client JavaScript logic.
  Future<Response> _handleAppJs(Request request) async {
    if (jsOverride != null) {
      return Response.ok(
        jsOverride!,
        headers: _assetHeaders(
          'application/javascript; charset=utf-8',
          isDynamic: true,
        ),
      );
    }
    final bytes = await _loadAssetBytes('assets/web/app.js');
    if (bytes != null) {
      return Response.ok(
        bytes,
        headers: _assetHeaders(
          'application/javascript; charset=utf-8',
          isDynamic: true,
        ),
      );
    }
    return Response.notFound('// JS asset not found');
  }

  /// Serves the web favicon icon.
  Future<Response> _handleFavicon(Request request) async {
    if (faviconOverride != null) {
      return Response.ok(
        faviconOverride!,
        headers: _assetHeaders('image/png', isDynamic: false),
      );
    }
    final bytes =
        await _loadAssetBytes('assets/icons/icon_flat.png') ??
        await _loadAssetBytes('assets/web/icon_flat.png');
    if (bytes != null) {
      return Response.ok(
        bytes,
        headers: _assetHeaders('image/png', isDynamic: false),
      );
    }
    return Response.notFound('Favicon asset not found');
  }

  /// Serves static assets located inside `assets/web/` dynamically.
  Future<Response> _handleStaticAsset(Request request) async {
    String filePath = request.url.path;
    if (filePath.startsWith('assets/web/')) {
      filePath = filePath.substring('assets/web/'.length);
    }
    final assetPath = 'assets/web/$filePath';
    final bytes = await _loadAssetBytes(assetPath);
    if (bytes != null) {
      final mime = _getMimeType(filePath);
      final isDynamic =
          filePath.endsWith('.js') ||
          filePath.endsWith('.css') ||
          filePath.endsWith('.html') ||
          filePath.endsWith('.webmanifest');
      return Response.ok(
        bytes,
        headers: _assetHeaders(mime, isDynamic: isDynamic),
      );
    }
    return Response.notFound('Asset not found: $filePath');
  }

  /// Formats standard asset headers with cache directives (strict no-cache for scripts/styles).
  static Map<String, String> _assetHeaders(
    String contentType, {
    required bool isDynamic,
  }) {
    return {
      'Content-Type': contentType,
      'Cache-Control': isDynamic
          ? 'no-cache, no-store, must-revalidate'
          : 'public, max-age=86400',
      if (isDynamic) 'Pragma': 'no-cache',
      if (isDynamic) 'Expires': '0',
    };
  }

  /// Headers for the compiled web bundle: content-hashed files are immutable,
  /// entrypoints and unhashed engine files revalidate so a reboot picks up a
  /// new build.
  static Map<String, String> _remoteAssetHeaders(
    String contentType, {
    required bool immutable,
  }) {
    return {
      'Content-Type': contentType,
      'Cache-Control': immutable
          ? 'public, max-age=31536000, immutable'
          : 'no-cache, no-store, must-revalidate',
      if (!immutable) 'Pragma': 'no-cache',
      if (!immutable) 'Expires': '0',
    };
  }

  /// Whether [filePath] carries a Flutter web content hash (`name.<hash>.ext`).
  static bool _isContentHashed(String filePath) {
    return RegExp(r'\.[0-9a-f]{8,}\.').hasMatch(filePath);
  }

  /// Determines MIME type based on file path extension.
  static String _getMimeType(String filePath) {
    if (filePath.endsWith('.js')) {
      return 'application/javascript; charset=utf-8';
    } else if (filePath.endsWith('.mjs')) {
      return 'text/javascript; charset=utf-8';
    } else if (filePath.endsWith('.wasm')) {
      return 'application/wasm';
    } else if (filePath.endsWith('.css')) {
      return 'text/css; charset=utf-8';
    } else if (filePath.endsWith('.html')) {
      return 'text/html; charset=utf-8';
    } else if (filePath.endsWith('.webmanifest')) {
      return 'application/manifest+json; charset=utf-8';
    } else if (filePath.endsWith('.png')) {
      return 'image/png';
    } else if (filePath.endsWith('.svg')) {
      return 'image/svg+xml';
    } else if (filePath.endsWith('.ico')) {
      return 'image/x-icon';
    } else if (filePath.endsWith('.ttf')) {
      return 'font/ttf';
    } else if (filePath.endsWith('.otf')) {
      return 'font/otf';
    } else if (filePath.endsWith('.woff2')) {
      return 'font/woff2';
    } else if (filePath.endsWith('.json') || filePath.endsWith('.map')) {
      return 'application/json';
    }
    return 'application/octet-stream';
  }
}
