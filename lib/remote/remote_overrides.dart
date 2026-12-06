import 'package:flutter_riverpod/misc.dart';
import 'package:wyrm/data/remote/remote_calendar_repository.dart';
import 'package:wyrm/data/remote/remote_card_layout_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/data/remote/remote_display_repository.dart';
import 'package:wyrm/data/remote/remote_habit_repository.dart';
import 'package:wyrm/data/remote/remote_reminder_repository.dart';
import 'package:wyrm/data/remote/remote_settings_repository.dart';
import 'package:wyrm/data/remote/remote_task_repository.dart';
import 'package:wyrm/data/repositories/calendar_repository.dart';
import 'package:wyrm/data/repositories/card_layout_repository.dart';
import 'package:wyrm/data/repositories/display_repository.dart';
import 'package:wyrm/data/repositories/habit_repository.dart';
import 'package:wyrm/data/repositories/reminder_repository.dart';
import 'package:wyrm/data/repositories/settings_repository.dart';
import 'package:wyrm/data/repositories/task_repository.dart';
import 'package:wyrm/remote/remote_connection.dart';
import 'package:wyrm/services/notifications/notification_gateway.dart';
import 'package:wyrm/services/ports/alarm_audio_gateway.dart';
import 'package:wyrm/services/remote/remote_alarm_audio_gateway.dart';
import 'package:wyrm/services/remote/remote_notification_gateway.dart';

/// Provider overrides the remote app installs so every shared notifier talks to
/// the desk instead of local storage or desk-only platform plugins.
List<Override> remoteOverrides(RemoteDeskStore store) {
  return [
    remoteDeskStoreProvider.overrideWithValue(store),
    calendarRepositoryProvider.overrideWithValue(
      RemoteCalendarRepository(store),
    ),
    cardLayoutRepositoryProvider.overrideWithValue(
      RemoteCardLayoutRepository(store),
    ),
    displayRepositoryProvider.overrideWithValue(RemoteDisplayRepository(store)),
    habitRepositoryProvider.overrideWithValue(RemoteHabitRepository(store)),
    reminderRepositoryProvider.overrideWithValue(
      RemoteReminderRepository(store),
    ),
    settingsRepositoryProvider.overrideWithValue(
      RemoteSettingsRepository(store),
    ),
    taskRepositoryProvider.overrideWithValue(RemoteTaskRepository(store)),
    notificationGatewayProvider.overrideWithValue(
      RemoteNotificationGateway(store),
    ),
    alarmAudioGatewayProvider.overrideWithValue(RemoteAlarmAudioGateway(store)),
  ];
}
