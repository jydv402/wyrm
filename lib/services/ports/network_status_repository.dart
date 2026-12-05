import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/network_status_factory.dart';

/// Reachability and address information for the desk's LAN web server.
class NetworkStatus {
  /// Local IPv4 address the desk advertises on the LAN.
  final String ipAddress;

  /// TCP port the web remote is served from.
  final int port;

  /// Whether the desk's web server is currently running.
  final bool isRunning;

  /// Creates a [NetworkStatus].
  const NetworkStatus({
    required this.ipAddress,
    required this.port,
    required this.isRunning,
  });

  /// Canonical URL a browser should open to reach the desk.
  String get serverUrl => 'http://$ipAddress:$port';
}

/// Portable source of [NetworkStatus] information.
///
/// The desk resolves its own interfaces and server slot; the remote reads the
/// handshake envelope reported by the desk.
abstract interface class NetworkStatusRepository {
  /// Loads the current reachability information.
  Future<NetworkStatus> loadStatus();
}

/// Provider exposing the [NetworkStatusRepository] for the active app role.
final networkStatusRepositoryProvider = Provider<NetworkStatusRepository>(
  (ref) => createNetworkStatusRepository(ref),
);

/// Reactive snapshot of the desk's network reachability.
final networkStatusProvider = FutureProvider<NetworkStatus>(
  (ref) => ref.watch(networkStatusRepositoryProvider).loadStatus(),
);
