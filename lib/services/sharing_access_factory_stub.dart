import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/ports/sharing_access.dart';

/// Web builds read sharing access from the desk snapshot; the remote
/// composition root overrides these with snapshot-backed implementations.
SharingAccess createSharingAccess(Ref ref) => const SharingAccess(
  hasPermission: false,
  hasPassword: false,
  canRevealPassword: false,
);

/// No-op sharing mutations until the desk is connected.
SharingAccessActions createSharingAccessActions(Ref ref) =>
    const _NoopSharingAccessActions();

class _NoopSharingAccessActions implements SharingAccessActions {
  const _NoopSharingAccessActions();

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> refreshPermission() async {}

  @override
  Future<bool> setPassword(String password) async => false;
}
