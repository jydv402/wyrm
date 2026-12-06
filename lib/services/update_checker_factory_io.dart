import 'dart:io';

import 'package:wyrm/features/update_checker/models/update_info.dart';
import 'package:wyrm/features/update_checker/services/update_checker_service.dart';
import 'package:wyrm/services/ports/update_checker.dart';

/// Builds the desk's plugin-backed update checker.
UpdateChecker createUpdateChecker() => LocalUpdateChecker();

/// Detects the tablet's ABI with `uname`, which needs `dart:io`.
String _detectAndroidArchitecture() {
  try {
    if (Platform.isAndroid) {
      final result = Process.runSync('uname', ['-m']);
      final raw = (result.stdout as String).trim().toLowerCase();
      if (raw.contains('aarch64') || raw.contains('arm64')) {
        return 'arm64-v8a';
      }
      if (raw.contains('arm')) return 'armeabi-v7a';
      if (raw.contains('x86_64') || raw.contains('amd64')) return 'x86_64';
    }
  } catch (_) {}
  return 'arm64-v8a';
}

/// [UpdateChecker] delegating to [UpdateCheckerService].
class LocalUpdateChecker implements UpdateChecker {
  final UpdateCheckerService _service;

  /// Creates a [LocalUpdateChecker].
  LocalUpdateChecker({UpdateCheckerService? service})
    : _service =
          service ??
          UpdateCheckerService(archResolver: _detectAndroidArchitecture);

  @override
  Future<UpdateInfo?> check({required String githubRepo}) =>
      _service.check(githubRepo: githubRepo);

  @override
  bool get canInstallUpdate => true;
}
