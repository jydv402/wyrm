import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/remote/remote_gate.dart';
import 'package:wyrm/theme/theme.dart';

/// Root widget of the WYRM Remote app, which drives a nearby desk over the LAN.
class RemoteApp extends ConsumerWidget {
  /// Creates a [RemoteApp].
  const RemoteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'WYRM Remote',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const RemoteGate(),
    );
  }
}
