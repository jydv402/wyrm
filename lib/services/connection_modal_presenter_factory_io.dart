import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/features/network/network_modal.dart';
import 'package:wyrm/services/ports/connection_modal_presenter.dart';

/// Opens the desk's local connection modal.
ConnectionModalPresenter createConnectionModalPresenter() =>
    (BuildContext context, WidgetRef ref) =>
        NetworkConnectionModal.show(context, ref);
