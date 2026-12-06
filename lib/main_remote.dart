import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/remote/remote_app.dart';
import 'package:wyrm/remote/remote_overrides.dart';
import 'package:wyrm/remote/url_strategy_stub.dart'
    if (dart.library.js_interop) 'package:wyrm/remote/url_strategy_web.dart';

void main() {
  usePathUrlStrategy();
  final store = RemoteDeskStore();
  runApp(
    ProviderScope(overrides: remoteOverrides(store), child: const RemoteApp()),
  );
}
