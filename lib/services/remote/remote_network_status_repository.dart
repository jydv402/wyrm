import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/remote/remote_connection.dart';
import 'package:wyrm/services/ports/network_status_repository.dart';

/// [NetworkStatusRepository] reading the desk's handshake envelope.
///
/// The remote has no local server, so the address it shows is the one the desk
/// reported over the socket.
class RemoteNetworkStatusRepository implements NetworkStatusRepository {
  /// Creates a [RemoteNetworkStatusRepository] over [store].
  const RemoteNetworkStatusRepository(this.store);

  /// Shared desk mirror this repository reads from.
  final RemoteDeskStore store;

  @override
  Future<NetworkStatus> loadStatus() async {
    final reported = store.serverUrl;
    final uri = reported == null ? null : Uri.tryParse(reported);
    return NetworkStatus(
      ipAddress: store.ipAddress ?? uri?.host ?? '127.0.0.1',
      port: uri?.port ?? 8080,
      isRunning: store.hasSnapshot,
    );
  }
}

/// Builds the remote's snapshot-backed network status source.
NetworkStatusRepository createRemoteNetworkStatusRepository(Ref ref) =>
    RemoteNetworkStatusRepository(ref.read(remoteDeskStoreProvider));
