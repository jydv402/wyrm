import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wyrm/core/backup/backup_format.dart';
import 'package:wyrm/data/remote/remote_sharing_client.dart';
import 'package:wyrm/remote/remote_connection.dart';
import 'package:wyrm/remote/remote_sharing.dart';
import 'package:wyrm/services/ports/backup_service.dart';

/// Backups over the desk's authenticated `/api/backup/*` endpoints.
///
/// Export opens the desk's download URL; import picks a local JSON file and
/// posts it to the desk, which then broadcasts the restored state to every
/// connected remote.
class RemoteBackupService implements BackupService {
  /// Creates a [RemoteBackupService] bound to [ref].
  const RemoteBackupService(this._ref);

  final Ref _ref;

  String get _token => _ref.read(remoteSharingProvider).token;

  Uri? get _endpoint => _ref.read(remoteConnectionProvider).endpoint;

  @override
  Future<BackupTransfer> exportBackup() async {
    final endpoint = _endpoint;
    final token = _token;
    if (endpoint == null) {
      return const BackupTransfer.failed(
        'Connect to a desk to export a backup.',
      );
    }
    if (token.isEmpty) {
      return const BackupTransfer.failed(
        'Unlock Sharing on the tablet to transfer backups.',
      );
    }
    final uri = endpoint.replace(
      path: '/api/backup/export',
      queryParameters: {'token': token},
    );
    try {
      final opened = await launchUrl(uri);
      return opened
          ? const BackupTransfer.saved('wyrm_backup.json (browser download)')
          : const BackupTransfer.failed('Could not start the download.');
    } catch (_) {
      return const BackupTransfer.failed('Could not start the download.');
    }
  }

  @override
  Future<BackupTransfer> pickBackupToImport() async {
    if (_token.isEmpty) {
      return const BackupTransfer.failed(
        'Unlock Sharing on the tablet to transfer backups.',
      );
    }
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'WYRM backup', extensions: ['json']),
        ],
      );
      if (file == null) return const BackupTransfer.cancelled();
      return BackupTransfer.selected(
        name: file.name,
        contents: await file.readAsString(),
      );
    } catch (_) {
      return const BackupTransfer.failed('Could not read that file.');
    }
  }

  @override
  bool isValidBackup(String contents) => BackupFormat.isBackupJson(contents);

  @override
  Future<bool> importBackup(String contents) async {
    final endpoint = _endpoint;
    final token = _token;
    if (endpoint == null || token.isEmpty) return false;
    final client = RemoteSharingClient(endpoint: endpoint);
    try {
      await client.restoreBackup(contents, token: token);
      return true;
    } on RemoteSharingException {
      return false;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }
}
