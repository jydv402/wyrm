import 'package:wyrm/features/tasks/task_model.dart';

/// Single write path and data source for task items.
abstract interface class TaskRepository {
  /// Loads all stored task items.
  Future<List<TaskItem>> loadTasks();

  /// Persists the updated list of task items.
  Future<void> saveTasks(List<TaskItem> tasks);
}
