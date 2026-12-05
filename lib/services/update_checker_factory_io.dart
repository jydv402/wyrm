import 'package:wyrm/features/update_checker/models/update_info.dart';
import 'package:wyrm/features/update_checker/services/update_checker_service.dart';
import 'package:wyrm/services/ports/update_checker.dart';

/// Builds the desk's plugin-backed update checker.
UpdateChecker createUpdateChecker() => LocalUpdateChecker();

/// [UpdateChecker] delegating to [UpdateCheckerService].
class LocalUpdateChecker implements UpdateChecker {
  final UpdateCheckerService _service;

  /// Creates a [LocalUpdateChecker].
  LocalUpdateChecker({UpdateCheckerService? service})
    : _service = service ?? UpdateCheckerService();

  @override
  Future<UpdateInfo?> check({required String githubRepo}) =>
      _service.check(githubRepo: githubRepo);

  @override
  bool get canInstallUpdate => true;
}
