import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/features/sharing/sharing_notifier.dart';
import 'package:wyrm/services/ports/sharing_access.dart';

/// Builds the desk's sharing snapshot from the live [sharingProvider].
SharingAccess createSharingAccess(Ref ref) {
  final state = ref.watch(
    sharingProvider.select(
      (s) => (
        hasPermission: s.hasPermission,
        hasPassword: s.hasPassword,
        password: s.password,
      ),
    ),
  );
  return SharingAccess(
    hasPermission: state.hasPermission,
    hasPassword: state.hasPassword,
    password: state.password,
    canRevealPassword: true,
  );
}

/// Builds the desk's sharing mutations.
SharingAccessActions createSharingAccessActions(Ref ref) =>
    _LocalSharingAccessActions(ref);

class _LocalSharingAccessActions implements SharingAccessActions {
  final Ref _ref;

  const _LocalSharingAccessActions(this._ref);

  @override
  Future<void> requestPermission() =>
      _ref.read(sharingProvider.notifier).requestPermission();

  @override
  Future<void> refreshPermission() =>
      _ref.read(sharingProvider.notifier).refreshPermissionAndDirectory();

  @override
  Future<bool> setPassword(String password) async =>
      _ref.read(sharingProvider.notifier).setPassword(password);
}
