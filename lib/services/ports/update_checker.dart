import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/features/update_checker/models/update_info.dart';
import 'package:wyrm/services/update_checker_factory.dart';

/// Portable GitHub release checker.
///
/// The desk can also install the downloaded APK; the remote can only open the
/// release page.
abstract interface class UpdateChecker {
  /// Fetches and compares the latest release for [githubRepo].
  Future<UpdateInfo?> check({required String githubRepo});

  /// Whether this role can install a downloaded update in place.
  bool get canInstallUpdate;
}

/// Provider exposing the [UpdateChecker] for the active app role.
final updateCheckerEngineProvider = Provider<UpdateChecker>(
  (ref) => createUpdateChecker(),
);
