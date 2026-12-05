/// Shade-action identifiers and shared timing constants for reminder alarms.
///
/// Kept free of plugin imports so the reminder coordinator and remote views can
/// reference an action without pulling `flutter_local_notifications` onto the
/// web graph.
abstract final class NotificationActions {
  /// Shade action identifier to dismiss/cancel a ringing reminder.
  static const String dismissId = 'dismiss';

  /// Shade action identifier to snooze a ringing reminder.
  static const String snoozeId = 'snooze';

  /// Default duration applied by the shade snooze action.
  static const Duration defaultSnoozeDuration = Duration(minutes: 10);
}
