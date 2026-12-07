import 'package:wyrm/data/ports/habit_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/features/habits/habit_model.dart';

/// [HabitRepository] backed by the desk's live snapshot and command channel.
///
/// Completions are sent as per-day `step_habit` deltas so the desk's own
/// clamping and key-removal rules stay authoritative.
class RemoteHabitRepository implements HabitRepository {
  /// Creates a [RemoteHabitRepository] over [store].
  const RemoteHabitRepository(this.store);

  /// Shared desk mirror this repository reads from and updates.
  final RemoteDeskStore store;

  @override
  Future<List<HabitItem>> loadHabits() async => store.habits;

  @override
  Future<void> saveHabits(List<HabitItem> habits) async {
    final previous = {for (final habit in store.habits) habit.id: habit};
    final nextIds = {for (final habit in habits) habit.id};

    for (final id in previous.keys) {
      if (!nextIds.contains(id)) store.send({'type': 'delete_habit', 'id': id});
    }

    for (final habit in habits) {
      final old = previous[habit.id];
      if (old == null) {
        store.send({
          'type': 'create_habit',
          'title': habit.title,
          'habit_type': habit.type.name,
          'target_value': habit.targetValue,
          'unit': habit.unit,
          'icon_name': habit.iconName,
        });
        continue;
      }

      if (old.title != habit.title ||
          old.type != habit.type ||
          old.targetValue != habit.targetValue ||
          old.unit != habit.unit ||
          old.iconName != habit.iconName) {
        store.send({
          'type': 'update_habit',
          'id': habit.id,
          'title': habit.title,
          'habit_type': habit.type.name,
          'target_value': habit.targetValue,
          'unit': habit.unit,
          'icon_name': habit.iconName,
        });
      }

      final dates = {...old.completions.keys, ...habit.completions.keys};
      for (final date in dates) {
        final delta =
            (habit.completions[date] ?? 0) - (old.completions[date] ?? 0);
        if (delta == 0) continue;
        store.send({
          'type': 'step_habit',
          'id': habit.id,
          'delta': delta,
          'date': date,
        });
      }
    }

    store.habits = List<HabitItem>.unmodifiable(habits);
  }
}
