import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/ports/habit_repository.dart';
import 'package:wyrm/data/repositories/default_repositories.dart';

export 'package:wyrm/data/ports/habit_repository.dart';

/// Provider exposing the [HabitRepository] for the active app role.
final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => createDefaultHabitRepository(),
);
