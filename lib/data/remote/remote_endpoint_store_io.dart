import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

const String _fileName = 'remote_endpoint.json';

Future<File> _endpointFile() async {
  final directory = await getApplicationSupportDirectory();
  return File('${directory.path}${Platform.pathSeparator}$_fileName');
}

/// Loads the last desk address entered on this device, if any.
Future<Uri?> loadRemoteEndpoint() async {
  try {
    final file = await _endpointFile();
    if (!await file.exists()) return null;
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map) return null;
    final raw = decoded['endpoint'];
    return raw is String ? Uri.tryParse(raw) : null;
  } catch (_) {
    return null;
  }
}

/// Persists the desk address so the next launch can reconnect.
Future<void> saveRemoteEndpoint(Uri endpoint) async {
  try {
    final file = await _endpointFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode({'endpoint': endpoint.toString()}));
  } catch (_) {
    // Storage is a convenience; a failed write must not block connecting.
  }
}
