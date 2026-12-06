import 'package:wyrm/features/update_checker/models/update_info.dart';
import 'package:wyrm/features/update_checker/services/update_checker_service.dart';
import 'package:wyrm/services/ports/update_checker.dart';

/// [UpdateChecker] that queries GitHub directly but never installs anything.
///
/// The release check runs in the browser or remote app; the result carries no
/// APK download link so the shared dialog opens the release page instead.
class RemoteUpdateChecker implements UpdateChecker {
  /// Creates a [RemoteUpdateChecker].
  RemoteUpdateChecker({UpdateCheckerService? service})
    : _service = service ?? UpdateCheckerService();

  final UpdateCheckerService _service;

  @override
  Future<UpdateInfo?> check({required String githubRepo}) async {
    final info = await _service.check(githubRepo: githubRepo);
    if (info == null) return null;
    return UpdateInfo(
      latestVersion: info.latestVersion,
      currentVersion: info.currentVersion,
      isUpdateAvailable: info.isUpdateAvailable,
      releaseUrl: info.releaseUrl,
      releaseNotes: info.releaseNotes,
      publishedAt: info.publishedAt,
    );
  }

  @override
  bool get canInstallUpdate => false;
}
