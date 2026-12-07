import 'package:file_selector/file_selector.dart';
import 'package:wyrm/remote/remote_sharing.dart';

/// Opens the platform's file picker and reads every chosen file for upload.
///
/// Returns an empty list when the person dismisses the picker.
Future<List<RemoteUploadFile>> pickFilesForUpload() async {
  final files = await openFiles();
  final uploads = <RemoteUploadFile>[];
  for (final file in files) {
    uploads.add(
      RemoteUploadFile(name: file.name, bytes: await file.readAsBytes()),
    );
  }
  return uploads;
}
