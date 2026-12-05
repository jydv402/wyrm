import 'package:wyrm/data/ports/calendar_repository.dart';
import 'package:wyrm/data/ports/card_layout_repository.dart';
import 'package:wyrm/data/ports/display_repository.dart';
import 'package:wyrm/data/ports/habit_repository.dart';
import 'package:wyrm/data/ports/reminder_repository.dart';
import 'package:wyrm/data/ports/settings_repository.dart';
import 'package:wyrm/data/ports/task_repository.dart';

/// Web builds have no local document store; every provider is overridden by the
/// remote composition root before first read.
Never _unimplemented(String name) {
  throw UnimplementedError(
    '$name must be overridden by the remote composition root.',
  );
}

CalendarRepository createDefaultCalendarRepository() =>
    _unimplemented('calendarRepositoryProvider');

CardLayoutRepository createDefaultCardLayoutRepository() =>
    _unimplemented('cardLayoutRepositoryProvider');

HabitRepository createDefaultHabitRepository() =>
    _unimplemented('habitRepositoryProvider');

ReminderRepository createDefaultReminderRepository() =>
    _unimplemented('reminderRepositoryProvider');

SettingsRepository createDefaultSettingsRepository() =>
    _unimplemented('settingsRepositoryProvider');

TaskRepository createDefaultTaskRepository() =>
    _unimplemented('taskRepositoryProvider');

DisplayRepository createDefaultDisplayRepository() =>
    _unimplemented('displayRepositoryProvider');
