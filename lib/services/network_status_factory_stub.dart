import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/ports/network_status_repository.dart';

/// Web builds have no local interfaces; the remote overrides this with the
/// desk's handshake envelope.
NetworkStatusRepository createNetworkStatusRepository(Ref ref) =>
    const _StubNetworkStatusRepository();

class _StubNetworkStatusRepository implements NetworkStatusRepository {
  const _StubNetworkStatusRepository();

  @override
  Future<NetworkStatus> loadStatus() async => const NetworkStatus(
    ipAddress: '127.0.0.1',
    port: 8081,
    isRunning: false,
  );
}
