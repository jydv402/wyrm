import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/features/network/network_info.dart';
import 'package:wyrm/server/server_provider.dart';
import 'package:wyrm/server/web_server.dart';
import 'package:wyrm/services/ports/network_status_repository.dart';

/// Builds the desk's interface-and-server-backed network status source.
NetworkStatusRepository createNetworkStatusRepository(Ref ref) =>
    LocalNetworkStatusRepository(ref);

/// [NetworkStatusRepository] resolving the tablet's live LAN address.
class LocalNetworkStatusRepository implements NetworkStatusRepository {
  final Ref _ref;

  /// Creates a [LocalNetworkStatusRepository].
  const LocalNetworkStatusRepository(this._ref);

  @override
  Future<NetworkStatus> loadStatus() async {
    final ip = await _ref.read(localIpProvider.future);
    final server = _ref.read(webServerProvider);
    return NetworkStatus(
      ipAddress: ip,
      port: server.port ?? ShelfWebServer.defaultPort,
      isRunning: true,
    );
  }
}
