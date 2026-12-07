import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/connection_modal_presenter_factory.dart';

/// Presents the desk's connection/QR sheet.
///
/// The desk opens its local modal; the remote forwards a command so the tablet
/// shows the sheet instead.
typedef ConnectionModalPresenter = Future<void> Function(
  BuildContext context,
  WidgetRef ref,
);

/// Provider exposing the platform-appropriate connection sheet presenter.
final connectionModalPresenterProvider = Provider<ConnectionModalPresenter>(
  (ref) => createConnectionModalPresenter(),
);
