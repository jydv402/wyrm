import 'package:wyrm/data/ports/calendar_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/features/calendar/calendar_model.dart';

/// [CalendarRepository] backed by the desk's live snapshot and command channel.
class RemoteCalendarRepository implements CalendarRepository {
  /// Creates a [RemoteCalendarRepository] over [store].
  const RemoteCalendarRepository(this.store);

  /// Shared desk mirror this repository reads from and updates.
  final RemoteDeskStore store;

  @override
  Future<List<CalendarMilestone>> loadMilestones() async => store.milestones;

  @override
  Future<void> saveMilestones(List<CalendarMilestone> milestones) async {
    final previous = {for (final item in store.milestones) item.id: item};
    final nextIds = {for (final item in milestones) item.id};

    for (final id in previous.keys) {
      if (!nextIds.contains(id)) {
        store.send({'type': 'delete_milestone', 'id': id});
      }
    }

    for (final milestone in milestones) {
      final old = previous[milestone.id];
      if (old == null) {
        store.send({
          'type': 'create_milestone',
          'title': milestone.title,
          'target_date': _dateKey(milestone.targetDate),
          'is_pinned': milestone.isPinned,
        });
      } else if (old.isPinned != milestone.isPinned) {
        store.send({'type': 'toggle_pin_milestone', 'id': milestone.id});
      }
    }

    store.milestones = List<CalendarMilestone>.unmodifiable(milestones);
  }

  static String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
