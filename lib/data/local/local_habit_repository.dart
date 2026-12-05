import 'package:wyrm/data/app_database.dart';
import 'package:wyrm/data/ports/habit_repository.dart';
import 'package:wyrm/features/habits/habit_model.dart';

/// Local-storage [HabitRepository] backed by the JSON document database.
class LocalHabitRepository implements HabitRepository {
  /// Creates a [LocalHabitRepository].
  const LocalHabitRepository();

  @override
  Future<List<HabitItem>> loadHabits() async {
    final raw = await AppDatabase.readSection('habits');
    return raw is List
        ? raw.whereType<Map<String, dynamic>>().map(HabitItem.fromJson).toList()
        : <HabitItem>[];
  }

  @override
  Future<void> saveHabits(List<HabitItem> habits) async {
    await AppDatabase.writeSection(
      'habits',
      habits.map((h) => h.toJson()).toList(),
    );
  }
}
