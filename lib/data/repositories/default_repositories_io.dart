import 'package:wyrm/data/local/local_calendar_repository.dart';
import 'package:wyrm/data/local/local_card_layout_repository.dart';
import 'package:wyrm/data/local/local_display_repository.dart';
import 'package:wyrm/data/local/local_habit_repository.dart';
import 'package:wyrm/data/local/local_reminder_repository.dart';
import 'package:wyrm/data/local/local_settings_repository.dart';
import 'package:wyrm/data/local/local_task_repository.dart';
import 'package:wyrm/data/ports/calendar_repository.dart';
import 'package:wyrm/data/ports/card_layout_repository.dart';
import 'package:wyrm/data/ports/display_repository.dart';
import 'package:wyrm/data/ports/habit_repository.dart';
import 'package:wyrm/data/ports/reminder_repository.dart';
import 'package:wyrm/data/ports/settings_repository.dart';
import 'package:wyrm/data/ports/task_repository.dart';

/// Default repositories for a build with local file storage (desk + tests).
CalendarRepository createDefaultCalendarRepository() =>
    const LocalCalendarRepository();

CardLayoutRepository createDefaultCardLayoutRepository() =>
    const LocalCardLayoutRepository();

HabitRepository createDefaultHabitRepository() => const LocalHabitRepository();

ReminderRepository createDefaultReminderRepository() =>
    const LocalReminderRepository();

SettingsRepository createDefaultSettingsRepository() =>
    const LocalSettingsRepository();

TaskRepository createDefaultTaskRepository() => const LocalTaskRepository();

DisplayRepository createDefaultDisplayRepository() =>
    const LocalDisplayRepository();
