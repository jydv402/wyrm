import 'package:wyrm/features/update_checker/models/update_info.dart';
import 'package:wyrm/services/ports/update_checker.dart';

/// Web builds defer release checks until the remote client is connected; the
/// remote composition root overrides this with its HTTP-only checker.
UpdateChecker createUpdateChecker() => const _StubUpdateChecker();

class _StubUpdateChecker implements UpdateChecker {
  const _StubUpdateChecker();

  @override
  Future<UpdateInfo?> check({required String githubRepo}) async => null;

  @override
  bool get canInstallUpdate => false;
}
