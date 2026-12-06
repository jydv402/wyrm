import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/config/card_layout_state.dart';
import 'package:wyrm/core/notifications/reminder_model.dart';
import 'package:wyrm/data/remote/remote_snapshot.dart';
import 'package:wyrm/features/calendar/calendar_model.dart';
import 'package:wyrm/features/habits/habit_model.dart';
import 'package:wyrm/features/reminder/active_alarm_state.dart';
import 'package:wyrm/features/tasks/task_model.dart';
import 'package:wyrm/services/notifications/notification_gateway.dart';

/// Mutable client-side mirror of the desk state, shared by every remote
/// repository and by the WebSocket connection that keeps it fresh.
///
/// Repositories read their current value from here and translate a full-list
/// save into the desk's command set. The command sink is attached by the
/// connection once the socket is open, so saves made before connecting are
/// harmless no-ops.
class RemoteDeskStore {
  /// Latest dashboard layout reported by the desk.
  CardLayoutConfig layout = const CardLayoutConfig();

  /// Latest application settings reported by the desk.
  AppSettingsConfig settings = const AppSettingsConfig();

  /// Latest task list reported by the desk.
  List<TaskItem> tasks = const <TaskItem>[];

  /// Latest habit list reported by the desk.
  List<HabitItem> habits = const <HabitItem>[];

  /// Latest reminder list reported by the desk.
  List<ReminderItem> reminders = const <ReminderItem>[];

  /// Currently ringing alarm, or `null` when idle.
  ActiveAlarmState? activeAlarm;

  /// Day highlighted on the desk.
  DateTime selectedDate = _todayMidnight();

  /// First day of the month the desk is showing.
  DateTime viewMonth = _monthStart(_todayMidnight());

  /// All milestones stored on the desk.
  List<CalendarMilestone> milestones = const <CalendarMilestone>[];

  /// Desk panel brightness.
  double brightness = 1.0;

  /// Whether the desk's connection modal is open.
  bool networkModalOpen = false;

  /// File-sharing metadata.
  RemoteSharingSnapshot sharing = RemoteSharingSnapshot.empty;

  /// OS notification and exact-alarm permissions reported by the desk.
  NotificationPermissionStatus reminderPermissions =
      const NotificationPermissionStatus();

  /// `http://ip:port` of the desk, when reported.
  String? serverUrl;

  /// LAN IP address of the desk, when reported.
  String? ipAddress;

  /// Whether at least one snapshot has been applied.
  bool hasSnapshot = false;

  bool Function(Map<String, dynamic> command)? _commandSink;

  /// Routes commands to the live socket, or clears the route with `null`.
  void bindCommandSink(bool Function(Map<String, dynamic> command)? sink) {
    _commandSink = sink;
  }

  /// Sends one desk command, returning `false` when no socket is attached.
  bool send(Map<String, dynamic> command) =>
      _commandSink?.call(command) ?? false;

  /// Merges every slice present in [snapshot], leaving absent slices untouched.
  void apply(RemoteSnapshot snapshot) {
    hasSnapshot = true;
    serverUrl = snapshot.serverUrl ?? serverUrl;
    ipAddress = snapshot.ipAddress ?? ipAddress;

    final layoutSlice = snapshot.layout;
    if (layoutSlice != null) layout = layoutSlice;

    final settingsSlice = snapshot.settings;
    if (settingsSlice != null) {
      settings = settingsSlice.applyTo(settings);
      final hasPassword = settingsSlice.hasSharingPassword;
      if (hasPassword != null) {
        sharing = RemoteSharingSnapshot(
          hasPermission: sharing.hasPermission,
          rootPath: sharing.rootPath,
          revision: sharing.revision,
          hasPassword: hasPassword,
        );
      }
    }

    final brightnessSlice = snapshot.brightness;
    if (brightnessSlice != null) brightness = brightnessSlice;

    final modalSlice = snapshot.networkModalOpen;
    if (modalSlice != null) networkModalOpen = modalSlice;

    final taskSlice = snapshot.tasks;
    if (taskSlice != null) tasks = List<TaskItem>.unmodifiable(taskSlice);

    final habitSlice = snapshot.habits;
    if (habitSlice != null) habits = List<HabitItem>.unmodifiable(habitSlice);

    final reminderSlice = snapshot.reminders;
    if (reminderSlice != null) {
      reminders = List<ReminderItem>.unmodifiable(reminderSlice);
    }

    if (snapshot.hasActiveAlarm) activeAlarm = snapshot.activeAlarm;

    final permissionsSlice = snapshot.reminderPermissions;
    if (permissionsSlice != null) reminderPermissions = permissionsSlice;

    final calendarSlice = snapshot.calendar;
    if (calendarSlice != null) {
      selectedDate = calendarSlice.selectedDate ?? selectedDate;
      viewMonth = calendarSlice.viewMonth ?? viewMonth;
      final milestonesSlice = calendarSlice.milestones;
      if (milestonesSlice != null) {
        milestones = List<CalendarMilestone>.unmodifiable(milestonesSlice);
      }
    }

    final sharingSlice = snapshot.sharing;
    if (sharingSlice != null) sharing = sharingSlice;
  }

  static DateTime _todayMidnight() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime _monthStart(DateTime date) =>
      DateTime(date.year, date.month, 1);
}
