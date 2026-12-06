import 'package:wyrm/data/ports/task_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/features/tasks/task_model.dart';

/// [TaskRepository] backed by the desk's live snapshot and command channel.
class RemoteTaskRepository implements TaskRepository {
  /// Creates a [RemoteTaskRepository] over [store].
  const RemoteTaskRepository(this.store);

  /// Shared desk mirror this repository reads from and updates.
  final RemoteDeskStore store;

  @override
  Future<List<TaskItem>> loadTasks() async => store.tasks;

  @override
  Future<void> saveTasks(List<TaskItem> tasks) async {
    final previous = {for (final task in store.tasks) task.id: task};
    final nextIds = {for (final task in tasks) task.id};

    for (final id in previous.keys) {
      if (!nextIds.contains(id)) store.send({'type': 'delete_task', 'id': id});
    }

    for (final task in tasks) {
      final old = previous[task.id];
      if (old == null) {
        store.send({
          'type': 'create_task',
          'title': task.title,
          'priority': task.priority,
        });
      } else if (old.isCompleted != task.isCompleted) {
        store.send({'type': 'toggle_task', 'id': task.id});
      }
    }

    store.tasks = List<TaskItem>.unmodifiable(tasks);
  }
}
