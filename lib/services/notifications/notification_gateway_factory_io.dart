import 'dart:async';

import 'package:wyrm/services/notifications/fln_notification_gateway.dart';
import 'package:wyrm/services/notifications/notification_gateway.dart';

/// Builds the Android/desktop notification gateway backed by the plugin.
NotificationGateway createNotificationGateway() => FlnNotificationGateway();

/// Releases plugin resources held by a gateway created by
/// [createNotificationGateway].
void disposeNotificationGateway(NotificationGateway gateway) {
  if (gateway is FlnNotificationGateway) {
    unawaited(gateway.dispose());
  }
}
