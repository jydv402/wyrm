import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/features/sharing/sharing_auth.dart';
import 'package:wyrm/services/ports/sharing_access.dart';

/// Builds a read-only [SharingAccess] from the desk's latest snapshot.
///
/// The remote can see whether a password is configured but never the password
/// itself; only the tablet may reveal or copy it.
SharingAccess createRemoteSharingAccess(RemoteDeskStore store) => SharingAccess(
  hasPermission: store.sharing.hasPermission,
  hasPassword: store.sharing.hasPassword,
  canRevealPassword: false,
);

/// Mutations the remote may perform on the desk's sharing settings.
class RemoteSharingAccessActions implements SharingAccessActions {
  /// Creates [RemoteSharingAccessActions] bound to [ref].
  const RemoteSharingAccessActions(this._ref);

  final Ref _ref;

  @override
  Future<void> requestPermission() async {
    // All Files Access is an Android grant; only the tablet can prompt for it.
  }

  @override
  Future<void> refreshPermission() async {
    // The desk reports the permission through its snapshot.
  }

  @override
  Future<bool> setPassword(String password) async {
    final trimmed = password.trim();
    if (trimmed.length < SharingAuthService.minPasswordLength) return false;
    _ref.read(appSettingsProvider.notifier).setSharingPassword(trimmed);
    return true;
  }
}
