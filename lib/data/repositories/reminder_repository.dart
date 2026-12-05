import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/ports/reminder_repository.dart';
import 'package:wyrm/data/repositories/default_repositories.dart';

export 'package:wyrm/data/ports/reminder_repository.dart';

/// Provider exposing the [ReminderRepository] for the active app role.
final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => createDefaultReminderRepository(),
);
