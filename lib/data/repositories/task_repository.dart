import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/ports/task_repository.dart';
import 'package:wyrm/data/repositories/default_repositories.dart';

export 'package:wyrm/data/ports/task_repository.dart';

/// Provider exposing the [TaskRepository] for the active app role.
final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => createDefaultTaskRepository(),
);
