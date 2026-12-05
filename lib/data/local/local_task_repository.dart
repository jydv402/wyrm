import 'package:wyrm/data/app_database.dart';
import 'package:wyrm/data/ports/task_repository.dart';
import 'package:wyrm/features/tasks/task_model.dart';

/// Local-storage [TaskRepository] backed by the JSON document database.
class LocalTaskRepository implements TaskRepository {
  /// Creates a [LocalTaskRepository].
  const LocalTaskRepository();

  @override
  Future<List<TaskItem>> loadTasks() async {
    final raw = await AppDatabase.readSection('tasks');
    return raw is List
        ? raw.whereType<Map<String, dynamic>>().map(TaskItem.fromJson).toList()
        : <TaskItem>[];
  }

  @override
  Future<void> saveTasks(List<TaskItem> tasks) async {
    await AppDatabase.writeSection(
      'tasks',
      tasks.map((t) => t.toJson()).toList(),
    );
  }
}
