import 'dart:async';

import 'package:wyrm/core/notifications/reminder_scheduler.dart';
import 'package:wyrm/services/notifications/notification_gateway.dart';

/// Benign [NotificationGateway] for platforms without a notification plugin.
///
/// The web remote never schedules local OS notifications (the desk owns them),
/// so every method resolves without side effects. Permission status stays
/// false until the remote composition root forwards desk permissions instead.
final class NoopNotificationGateway implements NotificationGateway {
  /// Creates a [NoopNotificationGateway].
  const NoopNotificationGateway();

  @override
  Future<void> initialize() async {}

  @override
  Future<String> resolveLocalTimezone() async => 'UTC';

  @override
  Future<NotificationPermissionStatus> permissionStatus() async =>
      const NotificationPermissionStatus();

  @override
  Future<bool> requestNotificationsPermission() async => false;

  @override
  Future<bool> requestExactAlarmsPermission() async => false;

  @override
  Future<bool> openSystemNotificationSettings() async => false;

  @override
  Future<void> zonedSchedule(
    ScheduledReminderRequest request, {
    bool exact = false,
  }) async {}

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<List<int>> pendingNotificationIds() async => const <int>[];

  @override
  Future<NotificationTapEvent?> getLaunchEvent() async => null;

  @override
  Stream<NotificationTapEvent> get responses =>
      const Stream<NotificationTapEvent>.empty();
}
