import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/app_database.dart';
import 'package:wyrm/data/database_service.dart';
import 'package:wyrm/services/ports/backup_service.dart';

/// Builds the desk's local-document backup service.
BackupService createBackupService(Ref ref) => LocalBackupService(ref);

/// [BackupService] backed by `AppDatabase` and the native file picker.
class LocalBackupService implements BackupService {
  final Ref _ref;

  /// Creates a [LocalBackupService].
  const LocalBackupService(this._ref);

  @override
  Future<BackupTransfer> exportBackup() async {
    final result = await AppDatabase.saveBackup();
    return switch (result.status) {
      BackupFileStatus.success => BackupTransfer.saved(
        result.location ?? AppDatabase.backupFileName,
      ),
      BackupFileStatus.cancelled => const BackupTransfer.cancelled(),
      BackupFileStatus.failed => BackupTransfer.failed(
        result.error ?? 'The backup transfer failed.',
      ),
    };
  }

  @override
  Future<BackupTransfer> pickBackupToImport() async {
    final result = await AppDatabase.openBackup();
    return switch (result.status) {
      BackupFileStatus.success => BackupTransfer.selected(
        name: result.location ?? AppDatabase.backupFileName,
        contents: result.contents ?? '',
      ),
      BackupFileStatus.cancelled => const BackupTransfer.cancelled(),
      BackupFileStatus.failed => BackupTransfer.failed(
        result.error ?? 'The backup transfer failed.',
      ),
    };
  }

  @override
  bool isValidBackup(String contents) => AppDatabase.isBackupJson(contents);

  @override
  Future<bool> importBackup(String contents) {
    return _ref.read(databaseServiceProvider).importAndReloadJson(contents);
  }
}
