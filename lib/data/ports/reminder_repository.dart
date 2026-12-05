import 'package:wyrm/core/notifications/reminder_model.dart';

/// Single write path and data source for reminder items.
abstract interface class ReminderRepository {
  /// Loads all stored reminder items.
  Future<List<ReminderItem>> loadReminders();

  /// Loads only enabled reminder items.
  Future<List<ReminderItem>> activeReminders();

  /// Persists the updated list of reminder items.
  Future<void> saveReminders(List<ReminderItem> reminders);
}
