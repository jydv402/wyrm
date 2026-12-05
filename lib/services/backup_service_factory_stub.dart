import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/ports/backup_service.dart';

/// Web builds cannot touch the desk's document store; the remote overrides this
/// with HTTP export/import.
BackupService createBackupService(Ref ref) => const _StubBackupService();

class _StubBackupService implements BackupService {
  const _StubBackupService();

  @override
  Future<BackupTransfer> exportBackup() async =>
      const BackupTransfer.failed('Connect to a desk to export a backup.');

  @override
  Future<BackupTransfer> pickBackupToImport() async =>
      const BackupTransfer.failed('Connect to a desk to import a backup.');

  @override
  bool isValidBackup(String contents) => false;

  @override
  Future<bool> importBackup(String contents) async => false;
}
