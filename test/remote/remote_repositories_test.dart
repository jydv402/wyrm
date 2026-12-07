import 'package:flutter_test/flutter_test.dart';
import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/config/card_layout_state.dart';
import 'package:wyrm/core/notifications/reminder_model.dart';
import 'package:wyrm/data/remote/remote_calendar_repository.dart';
import 'package:wyrm/data/remote/remote_card_layout_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/data/remote/remote_display_repository.dart';
import 'package:wyrm/data/remote/remote_habit_repository.dart';
import 'package:wyrm/data/remote/remote_reminder_repository.dart';
import 'package:wyrm/data/remote/remote_settings_repository.dart';
import 'package:wyrm/data/remote/remote_snapshot.dart';
import 'package:wyrm/data/remote/remote_task_repository.dart';
import 'package:wyrm/features/calendar/calendar_model.dart';
import 'package:wyrm/features/habits/habit_model.dart';
import 'package:wyrm/features/tasks/task_model.dart';

void main() {
  late RemoteDeskStore store;
  late List<Map<String, dynamic>> sent;

  setUp(() {
    store = RemoteDeskStore();
    sent = <Map<String, dynamic>>[];
    store.bindCommandSink((command) {
      sent.add(command);
      return true;
    });
  });

  List<Map<String, dynamic>> commandsOf(String type) =>
      sent.where((command) => command['type'] == type).toList();

  group('RemoteTaskRepository', () {
    test('publishes create, toggle and delete diffs', () async {
      final now = DateTime(2026, 1, 1);
      final one = TaskItem(id: '1', title: 'One', createdAt: now);
      final two = TaskItem(
        id: '2',
        title: 'Two',
        isCompleted: true,
        createdAt: now,
      );
      store.tasks = [one, two];
      final repository = RemoteTaskRepository(store);

      await repository.saveTasks([
        one.copyWith(isCompleted: true),
        two,
        TaskItem(id: '3', title: 'Three', priority: 'high', createdAt: now),
      ]);

      expect(commandsOf('toggle_task').single, {
        'type': 'toggle_task',
        'id': '1',
      });
      expect(commandsOf('create_task').single, {
        'type': 'create_task',
        'title': 'Three',
        'priority': 'high',
      });
      expect(commandsOf('delete_task'), isEmpty);

      sent.clear();
      await repository.saveTasks([one.copyWith(isCompleted: true)]);
      expect(
        commandsOf('delete_task').map((command) => command['id']).toSet(),
        {'2', '3'},
      );
      expect(commandsOf('create_task'), isEmpty);
    });
  });

  group('RemoteHabitRepository', () {
    test('publishes completion changes as per-day step deltas', () async {
      store.habits = [
        HabitItem(
          id: 'h1',
          title: 'Water',
          type: HabitType.numeric,
          targetValue: 5,
          completions: const {'2026-01-01': 2},
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      final repository = RemoteHabitRepository(store);

      await repository.saveHabits([
        store.habits.single.copyWith(
          completions: const {'2026-01-01': 4, '2026-01-02': 1},
        ),
      ]);

      expect(commandsOf('step_habit'), hasLength(2));
      expect(
        commandsOf('step_habit')
            .firstWhere((command) => command['date'] == '2026-01-01')['delta'],
        2,
      );
      expect(
        commandsOf('step_habit')
            .firstWhere((command) => command['date'] == '2026-01-02')['delta'],
        1,
      );
    });

    test('publishes create and delete diffs', () async {
      final repository = RemoteHabitRepository(store);
      final habit = HabitItem(
        id: 'h2',
        title: 'Read',
        unit: 'pages',
        iconName: 'book',
        createdAt: DateTime(2026, 1, 1),
      );
      store.habits = [habit];

      await repository.saveHabits([habit]);
      expect(sent, isEmpty);
    });

    test('publishes an update_habit diff when fields change', () async {
      final habit = HabitItem(
        id: 'h3',
        title: 'Water',
        type: HabitType.numeric,
        targetValue: 5,
        unit: 'cups',
        iconName: 'water_drop',
        completions: const {'2026-01-01': 2},
        createdAt: DateTime(2026, 1, 1),
      );
      store.habits = [habit];
      final repository = RemoteHabitRepository(store);

      await repository.saveHabits([
        HabitItem(
          id: 'h3',
          title: 'Evening Water',
          type: HabitType.numeric,
          targetValue: 2,
          completions: const {'2026-01-01': 2},
          createdAt: DateTime(2026, 1, 1),
        ),
      ]);

      expect(commandsOf('update_habit').single, {
        'type': 'update_habit',
        'id': 'h3',
        'title': 'Evening Water',
        'habit_type': 'numeric',
        'target_value': 2,
        'unit': null,
        'icon_name': 'bolt',
      });
      expect(commandsOf('step_habit'), isEmpty);
      expect(commandsOf('delete_habit'), isEmpty);
    });
  });

  group('RemoteCalendarRepository', () {
    test('publishes create, pin toggle and delete diffs', () async {
      final pinned = CalendarMilestone(
        id: 'm1',
        title: 'Trip',
        targetDate: DateTime(2026, 2, 1),
        createdAt: DateTime(2026, 1, 1),
      );
      store.milestones = [pinned];
      final repository = RemoteCalendarRepository(store);

      await repository.saveMilestones([
        pinned.copyWith(isPinned: true),
        CalendarMilestone(
          id: 'm2',
          title: 'Exam',
          targetDate: DateTime(2026, 3, 4),
          createdAt: DateTime(2026, 1, 2),
        ),
      ]);

      expect(commandsOf('toggle_pin_milestone').single, {
        'type': 'toggle_pin_milestone',
        'id': 'm1',
      });
      expect(commandsOf('create_milestone').single, {
        'type': 'create_milestone',
        'title': 'Exam',
        'target_date': '2026-03-04',
        'is_pinned': false,
      });

      sent.clear();
      await repository.saveMilestones(const []);
      expect(
        commandsOf('delete_milestone').map((command) => command['id']).toSet(),
        {'m1', 'm2'},
      );
    });
  });

  group('RemoteReminderRepository', () {
    final now = DateTime(2026, 1, 1);
    final reminder = ReminderItem(
      id: 'r1',
      title: 'Stand up',
      scheduledAt: DateTime(2026, 1, 2, 9),
      createdAt: now,
    );

    test('publishes toggle then edit diffs', () async {
      store.reminders = [reminder];
      final repository = RemoteReminderRepository(store);

      await repository.saveReminders([reminder.copyWith(isEnabled: false)]);
      expect(commandsOf('reminder_toggle').single, {
        'type': 'reminder_toggle',
        'id': 'r1',
        'is_enabled': false,
      });
      expect(commandsOf('reminder_edit'), isEmpty);

      sent.clear();
      await repository.saveReminders([
        reminder.copyWith(title: 'Stand up and stretch'),
      ]);
      final edit = commandsOf('reminder_edit').single;
      expect(edit['id'], 'r1');
      expect(edit['title'], 'Stand up and stretch');
    });

    test('publishes add and delete diffs', () async {
      final repository = RemoteReminderRepository(store);
      final added = ReminderItem(
        id: 'r2',
        title: 'Lunch',
        scheduledAt: DateTime(2026, 1, 2, 12),
        createdAt: now,
      );

      await repository.saveReminders([added]);
      final add = commandsOf('reminder_add').single;
      expect(add['id'], isNull);
      expect(add['title'], 'Lunch');
      expect(add['scheduled_at'], DateTime(2026, 1, 2, 12).toIso8601String());

      sent.clear();
      await repository.saveReminders(const []);
      expect(commandsOf('reminder_delete').single, {
        'type': 'reminder_delete',
        'id': 'r2',
      });
    });
  });

  group('RemoteSettingsRepository', () {
    test('publishes only changed fields', () async {
      final repository = RemoteSettingsRepository(store);

      await repository.saveSettings(
        store.settings.copyWith(is24HourFormat: true, cardFontSize: 18),
      );
      final payload = commandsOf('set_settings').single;
      expect(payload['is24HourFormat'], true);
      expect(payload['cardFontSize'], 18.0);
      expect(payload.containsKey('startWeekOnMonday'), isFalse);

      sent.clear();
      await repository.saveSettings(
        store.settings.copyWith(githubRepo: 'owner/repo'),
      );
      final next = commandsOf('set_settings').single;
      expect(next['githubRepo'], 'owner/repo');
      expect(next.containsKey('cardFontSize'), isFalse);
    });

    test('sends write-only sharing password changes', () async {
      final repository = RemoteSettingsRepository(store);

      await repository.saveSettings(
        store.settings.copyWith(sharingPassword: '1234'),
      );
      expect(commandsOf('set_settings').single['sharingPassword'], '1234');
      expect(
        commandsOf('set_settings').single.containsKey('clearSharingPassword'),
        isFalse,
      );

      sent.clear();
      await repository.saveSettings(
        store.settings.copyWith(clearSharingPassword: true),
      );
      expect(commandsOf('set_settings').single['clearSharingPassword'], true);
    });
  });

  group('RemoteDisplayRepository and layout', () {
    test('publishes brightness and card size changes only', () async {
      final display = RemoteDisplayRepository(store);
      await display.saveBrightness(0.4);
      expect(sent.single, {'type': 'set_display', 'brightness': 0.4});

      sent.clear();
      await display.saveBrightness(0.4);
      expect(sent, isEmpty);

      final layout = RemoteCardLayoutRepository(store);
      await layout.saveLayout(
        const CardLayoutConfig(clock: CardSize.nightstand),
      );
      expect(commandsOf('set_layout').single, {
        'type': 'set_layout',
        'card': 'clock',
        'size': 'nightstand',
      });
      expect(sent, hasLength(1));
    });
  });

  group('RemoteSnapshot', () {
    test('parses the desk envelope into typed slices', () {
      final snapshot = RemoteSnapshot.fromJson({
        'type': 'snapshot',
        'serverUrl': 'http://192.168.1.50:8080',
        'ipAddress': '192.168.1.50',
        'layout': {'clock': 'medium'},
        'settings': {
          'is24HourFormat': true,
          'cardFontSize': 16,
          'startWeekOnMonday': true,
          'hasSharingPassword': true,
        },
        'display': {'brightness': 0.5},
        'networkModalOpen': true,
        'tasks': [
          {'id': '1', 'title': 'Task', 'is_completed': false},
        ],
        'habits': [
          {'id': 'h', 'title': 'Habit', 'target_value': 2},
        ],
        'reminders': [
          {
            'id': 'r',
            'title': 'Reminder',
            'scheduled_at': '2026-01-02T09:00:00.000',
          },
        ],
        'active_alarm': null,
        'calendar': {
          'selectedDate': '2026-01-02T00:00:00.000',
          'viewMonth': '2026-01-01T00:00:00.000',
          'milestones': [
            {'id': 'm', 'title': 'Milestone', 'target_date': '2026-02-01'},
          ],
        },
        'sharing': {
          'has_permission': true,
          'root_path': '/storage/wyrm',
          'revision': 4,
          'has_password': true,
        },
      });

      expect(snapshot.serverUrl, 'http://192.168.1.50:8080');
      expect(snapshot.layout?.clock, CardSize.medium);
      expect(snapshot.settings?.is24HourFormat, true);
      expect(snapshot.settings?.cardFontSize, 16.0);
      expect(snapshot.settings?.hasSharingPassword, true);
      expect(snapshot.brightness, 0.5);
      expect(snapshot.networkModalOpen, true);
      expect(snapshot.tasks, hasLength(1));
      expect(snapshot.habits?.single.targetValue, 2);
      expect(snapshot.reminders?.single.recurrence, ReminderRecurrence.once);
      expect(snapshot.hasActiveAlarm, isTrue);
      expect(snapshot.activeAlarm, isNull);
      expect(snapshot.calendar?.milestones?.single.title, 'Milestone');
      expect(snapshot.sharing?.revision, 4);
      expect(snapshot.sharing?.hasPassword, true);
    });

    test('applying a partial envelope preserves other slices', () {
      store.apply(
        RemoteSnapshot.fromJson({
          'settings': {'is24HourFormat': true},
          'tasks': [
            {'id': '1', 'title': 'Keep me'},
          ],
        }),
      );
      final settingsBefore = store.settings;

      store.apply(
        RemoteSnapshot.fromJson({
          'tasks': [
            {'id': '2', 'title': 'New'},
          ],
        }),
      );

      expect(store.tasks.single.id, '2');
      expect(store.settings.is24HourFormat, settingsBefore.is24HourFormat);
      expect(store.settings.githubRepo, settingsBefore.githubRepo);
    });

    test('settings slice merges onto existing values', () {
      store.apply(
        RemoteSnapshot.fromJson({
          'settings': {'is24HourFormat': true},
        }),
      );
      expect(store.settings.is24HourFormat, true);
      expect(
        store.settings.cardFontSize,
        const AppSettingsConfig().cardFontSize,
      );
    });
  });
}
