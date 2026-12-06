import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/remote/remote_connection.dart';

/// Asks the desk to open its own connection/QR sheet.
///
/// The remote cannot show the tablet's local modal, so tapping "Show QR" in the
/// shared settings page forwards a `toggle_network_modal` command instead.
Future<void> remoteConnectionModalPresenter(
  BuildContext context,
  WidgetRef ref,
) async {
  ref.read(remoteDeskStoreProvider).send(const <String, dynamic>{
    'type': 'toggle_network_modal',
    'open': true,
  });
}
