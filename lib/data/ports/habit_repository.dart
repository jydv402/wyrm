import 'package:wyrm/features/habits/habit_model.dart';

/// Single write path and data source for habit items.
abstract interface class HabitRepository {
  /// Loads all stored habit items.
  Future<List<HabitItem>> loadHabits();

  /// Persists the updated list of habit items.
  Future<void> saveHabits(List<HabitItem> habits);
}
