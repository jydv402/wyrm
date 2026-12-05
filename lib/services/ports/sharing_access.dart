import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/sharing_access_factory.dart';

/// Read-only snapshot of LAN file-sharing access for the settings panel.
class SharingAccess {
  /// Whether the device currently holds All Files Access.
  final bool hasPermission;

  /// Whether a sharing password is configured.
  final bool hasPassword;

  /// The plaintext password when [canRevealPassword] is true, else `null`.
  final String? password;

  /// Whether this role may show/copy the plaintext password.
  ///
  /// The remote can set a password but must never read the desk's one.
  final bool canRevealPassword;

  /// Creates a [SharingAccess].
  const SharingAccess({
    required this.hasPermission,
    required this.hasPassword,
    required this.canRevealPassword,
    this.password,
  });
}

/// Mutations for the sharing settings panel.
abstract interface class SharingAccessActions {
  /// Requests All Files Access and refreshes the listing.
  Future<void> requestPermission();

  /// Re-checks the current permission without prompting.
  Future<void> refreshPermission();

  /// Sets the sharing password, returning `false` when it is too short.
  Future<bool> setPassword(String password);
}

/// Provider exposing the sharing access snapshot for the active app role.
final sharingAccessProvider = Provider<SharingAccess>(
  (ref) => createSharingAccess(ref),
);

/// Provider exposing the sharing access actions for the active app role.
final sharingAccessActionsProvider = Provider<SharingAccessActions>(
  (ref) => createSharingAccessActions(ref),
);
