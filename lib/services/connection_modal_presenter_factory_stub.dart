import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/ports/connection_modal_presenter.dart';

/// Web builds cannot show the desk's modal; the remote overrides this to send
/// a command to the tablet.
ConnectionModalPresenter createConnectionModalPresenter() =>
    (BuildContext context, WidgetRef ref) async {};
