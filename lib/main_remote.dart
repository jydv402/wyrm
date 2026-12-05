import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/remote/remote_app.dart';
import 'package:wyrm/remote/url_strategy_stub.dart'
    if (dart.library.js_interop) 'package:wyrm/remote/url_strategy_web.dart';

void main() {
  usePathUrlStrategy();
  runApp(const ProviderScope(child: RemoteApp()));
}
