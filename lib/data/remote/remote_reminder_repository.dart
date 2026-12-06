import 'package:wyrm/core/notifications/reminder_model.dart';
import 'package:wyrm/data/ports/reminder_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';

/// [ReminderRepository] backed by the desk's live snapshot and command channel.
class RemoteReminderRepository implements ReminderRepository {
  /// Creates a [RemoteReminderRepository] over [store].
  const RemoteReminderRepository(this.store);

  /// Shared desk mirror this repository reads from and updates.
  final RemoteDeskStore store;

  @override
  Future<List<ReminderItem>> loadReminders() async => store.reminders;

  @override
  Future<List<ReminderItem>> activeReminders() async =>
      store.reminders.where((item) => item.isEnabled).toList();

  @override
  Future<void> saveReminders(List<ReminderItem> reminders) async {
    final previous = {for (final item in store.reminders) item.id: item};
    final nextIds = {for (final item in reminders) item.id};

    for (final id in previous.keys) {
      if (!nextIds.contains(id)) {
        store.send({'type': 'reminder_delete', 'id': id});
      }
    }

    for (final item in reminders) {
      final old = previous[item.id];
      if (old == null) {
        store.send({'type': 'reminder_add', ..._payload(item)});
      } else if (_sameEditableFields(old, item)) {
        if (old.isEnabled != item.isEnabled) {
          store.send({
            'type': 'reminder_toggle',
            'id': item.id,
            'is_enabled': item.isEnabled,
          });
        } else if (old.snoozedUntil != item.snoozedUntil &&
            item.snoozedUntil != null) {
          // Snooze is a desk-side alarm action; the diff carries the remaining
          // minutes because the desk clamps and re-anchors its own clock.
          final minutes = item.snoozedUntil!
              .difference(DateTime.now())
              .inMinutes
              .clamp(1, 120);
          store.send({
            'type': 'reminder_edit',
            'id': item.id,
            'snooze_minutes': minutes,
          });
        }
      } else {
        store.send({'type': 'reminder_edit', 'id': item.id, ..._payload(item)});
      }
    }

    store.reminders = List<ReminderItem>.unmodifiable(reminders);
  }

  static Map<String, dynamic> _payload(ReminderItem item) {
    return {
      'title': item.title,
      'scheduled_at': item.scheduledAt.toIso8601String(),
      'recurrence': item.recurrence.apiName,
      'custom_weekdays': item.customWeekdays,
      'is_enabled': item.isEnabled,
    };
  }

  /// Fields the desk edits through `reminder_edit`, excluding local-only
  /// snooze/trigger timestamps that alarm commands own.
  static bool _sameEditableFields(ReminderItem a, ReminderItem b) {
    return a.title == b.title &&
        a.scheduledAt == b.scheduledAt &&
        a.recurrence == b.recurrence &&
        _sameDays(a.customWeekdays, b.customWeekdays);
  }

  static bool _sameDays(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
