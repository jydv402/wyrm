import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/status.dart' as ws_status;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:wyrm/data/remote/remote_snapshot.dart';

/// Lifecycle of the WebSocket link to the desk.
enum RemoteLinkStatus {
  /// No connection attempted yet.
  idle,

  /// A socket is being opened.
  connecting,

  /// The socket is open and snapshots are flowing.
  connected,

  /// The socket closed or could not open.
  disconnected,
}

/// Transport for one desk endpoint: the live WebSocket command/state channel
/// plus plain REST helpers for file sharing and backup transfers.
class RemoteTransport {
  /// Desk origin, e.g. `http://192.168.1.50:8080`.
  final Uri endpoint;

  /// Called for every `snapshot` / `state_update` envelope.
  final void Function(RemoteSnapshot snapshot) onSnapshot;

  /// Called when the link state changes.
  final void Function(RemoteLinkStatus status, {String? error}) onStatus;

  /// Called with the latest ping round-trip time in milliseconds.
  final void Function(int latencyMs) onLatency;

  /// Creates a [RemoteTransport] for [endpoint].
  RemoteTransport({
    required this.endpoint,
    required this.onSnapshot,
    required this.onStatus,
    required this.onLatency,
  });

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _heartbeat;
  Timer? _reconnect;
  int _attempt = 0;
  bool _disposed = false;
  bool _manualClose = false;
  int _lastPingAt = 0;

  /// Opens the socket and keeps it alive. Safe to call repeatedly.
  Future<void> connect() async {
    if (_disposed || _channel != null) return;
    _manualClose = false;
    _reconnect?.cancel();
    _reconnect = null;
    onStatus(RemoteLinkStatus.connecting);

    final wsUri = endpoint.replace(
      scheme: endpoint.scheme == 'https' ? 'wss' : 'ws',
      path: '/ws',
    );

    try {
      final channel = WebSocketChannel.connect(wsUri);
      await channel.ready.timeout(const Duration(seconds: 6));
      if (_disposed || _manualClose) {
        await channel.sink.close(ws_status.goingAway);
        return;
      }

      _channel = channel;
      _attempt = 0;
      _subscription = channel.stream.listen(
        _handleMessage,
        onDone: () => _handleClosed(),
        onError: (Object _) => _handleClosed(),
        cancelOnError: true,
      );
      _startHeartbeat();
      onStatus(RemoteLinkStatus.connected);
    } catch (_) {
      _handleClosed(
        error:
            'Could not reach the desk. Check the address and that both '
            'devices are on the same Wi-Fi.',
      );
    }
  }

  /// Closes the socket and stops reconnecting until [connect] is called again.
  Future<void> close() async {
    _manualClose = true;
    _disposed = true;
    _reconnect?.cancel();
    _reconnect = null;
    _stopHeartbeat();
    await _subscription?.cancel();
    _subscription = null;
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      try {
        await channel.sink.close(ws_status.normalClosure);
      } catch (_) {}
    }
    onStatus(RemoteLinkStatus.idle);
  }

  /// Sends one command over the socket, returning `false` when it is not open.
  bool send(Map<String, dynamic> command) {
    final channel = _channel;
    if (channel == null) return false;
    try {
      channel.sink.add(jsonEncode(command));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// GETs [path] from the desk, resolving it against [endpoint].
  Future<http.Response> get(String path, {Map<String, String>? headers}) {
    return http.get(endpoint.resolve(path), headers: headers);
  }

  /// POSTs a JSON body to [path] on the desk.
  Future<http.Response> postJson(
    String path,
    Map<String, dynamic> body, {
    Map<String, String>? headers,
  }) {
    return http.post(
      endpoint.resolve(path),
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json', ...?headers},
    );
  }

  void _handleMessage(dynamic raw) {
    final Map<String, dynamic> decoded;
    try {
      final value = jsonDecode(raw.toString());
      if (value is! Map) return;
      decoded = Map<String, dynamic>.from(value);
    } catch (_) {
      return;
    }

    switch (decoded['type']) {
      case 'pong':
        final sentAt = decoded['timestamp'];
        if (sentAt is num && _lastPingAt > 0) {
          final elapsed =
              DateTime.now().millisecondsSinceEpoch - sentAt.toInt();
          onLatency(elapsed < 1 ? 1 : elapsed);
        }
      case 'snapshot':
      case 'state_update':
        onSnapshot(RemoteSnapshot.fromJson(decoded));
    }
  }

  void _startHeartbeat() {
    _stopHeartbeat();
    _heartbeat = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_channel == null) return;
      _lastPingAt = DateTime.now().millisecondsSinceEpoch;
      send({'type': 'ping', 'timestamp': _lastPingAt});
    });
  }

  void _stopHeartbeat() {
    _heartbeat?.cancel();
    _heartbeat = null;
  }

  void _handleClosed({String? error}) {
    _stopHeartbeat();
    unawaited(_subscription?.cancel());
    _subscription = null;
    _channel = null;
    if (_disposed) return;

    onStatus(RemoteLinkStatus.disconnected, error: error);
    if (_manualClose) return;

    final seconds = (1 << _attempt).clamp(2, 15).toInt();
    final delay = Duration(seconds: seconds);
    if (_attempt < 4) _attempt++;
    _reconnect?.cancel();
    _reconnect = Timer(delay, () => unawaited(connect()));
  }
}
