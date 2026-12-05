import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/backup_service_factory.dart';

/// How a backup export or import attempt ended.
enum BackupTransferStatus {
  /// The file was written, or read and accepted.
  success,

  /// The person dismissed the file picker; nothing changed.
  cancelled,

  /// The transfer failed; [BackupTransfer.error] explains why.
  failed,
}

/// Outcome of a backup export or import attempt.
class BackupTransfer {
  /// What happened.
  final BackupTransferStatus status;

  /// Absolute path on desktop, or the document's display name on Android.
  final String? location;

  /// Raw JSON read from a successful import pick.
  final String? contents;

  /// Human-readable reason when [status] is
  /// [BackupTransferStatus.failed].
  final String? error;

  const BackupTransfer._(
    this.status, {
    this.location,
    this.contents,
    this.error,
  });

  /// A backup file was written to [location].
  const BackupTransfer.saved(String location)
    : this._(BackupTransferStatus.success, location: location);

  /// A backup file named [name] was read; [contents] is its text.
  const BackupTransfer.selected({
    required String name,
    required String contents,
  }) : this._(BackupTransferStatus.success, location: name, contents: contents);

  /// The person dismissed the picker.
  const BackupTransfer.cancelled()
    : this._(BackupTransferStatus.cancelled);

  /// The transfer failed for [error].
  const BackupTransfer.failed(String error)
    : this._(BackupTransferStatus.failed, error: error);
}

/// Portable export/import of the whole database document.
///
/// The desk reads and writes the local document store; the remote uses the
/// desk's authenticated backup endpoints.
abstract interface class BackupService {
  /// Writes the current database to a user-chosen location.
  Future<BackupTransfer> exportBackup();

  /// Lets the person pick a backup file and reads its text.
  Future<BackupTransfer> pickBackupToImport();

  /// Whether [contents] is a structurally valid WYRM backup.
  bool isValidBackup(String contents);

  /// Replaces the current database, reloading every provider on success.
  Future<bool> importBackup(String contents);
}

/// Provider exposing the [BackupService] for the active app role.
final backupServiceProvider = Provider<BackupService>(
  (ref) => createBackupService(ref),
);
