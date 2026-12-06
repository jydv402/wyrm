import 'dart:async';

import 'package:wyrm/core/notifications/reminder_scheduler.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/services/notifications/notification_gateway.dart';

/// [NotificationGateway] that forwards permission requests to the desk.
///
/// The remote never schedules OS notifications itself: the desk owns the
/// schedule, and the remote only mirrors the resulting permission flags and
/// alarm state through its snapshots.
class RemoteNotificationGateway implements NotificationGateway {
  /// Creates a [RemoteNotificationGateway] over [store].
  const RemoteNotificationGateway(this.store);

  /// Shared desk mirror used for permission reads and command dispatch.
  final RemoteDeskStore store;

  @override
  Future<void> initialize() async {}

  @override
  Future<String> resolveLocalTimezone() async => 'UTC';

  @override
  Future<NotificationPermissionStatus> permissionStatus() async =>
      store.reminderPermissions;

  @override
  Future<bool> requestNotificationsPermission() async =>
      _send('reminder_request_notifications');

  @override
  Future<bool> requestExactAlarmsPermission() async =>
      _send('reminder_request_exact_alarms');

  @override
  Future<bool> openSystemNotificationSettings() async =>
      _send('reminder_open_settings');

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

  bool _send(String type) => store.send(<String, dynamic>{'type': type});
}
