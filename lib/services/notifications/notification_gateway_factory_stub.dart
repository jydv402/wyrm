import 'package:wyrm/services/notifications/noop_notification_gateway.dart';
import 'package:wyrm/services/notifications/notification_gateway.dart';

/// Web builds have no local notification plugin; the remote forwards desk
/// permissions instead of scheduling locally.
NotificationGateway createNotificationGateway() =>
    const NoopNotificationGateway();

/// No-op disposal for the plugin-free gateway.
void disposeNotificationGateway(NotificationGateway gateway) {}
