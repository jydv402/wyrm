import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/config/card_layout_state.dart';
import 'package:wyrm/core/notifications/reminder_model.dart';
import 'package:wyrm/features/calendar/calendar_model.dart';
import 'package:wyrm/features/habits/habit_model.dart';
import 'package:wyrm/features/reminder/active_alarm_state.dart';
import 'package:wyrm/features/tasks/task_model.dart';
import 'package:wyrm/services/notifications/notification_gateway.dart';

/// Metadata the desk publishes about its LAN file-sharing surface.
class RemoteSharingSnapshot {
  /// Whether the desk currently holds All Files Access.
  final bool hasPermission;

  /// Root directory the desk scopes shared files to, when known.
  final String rootPath;

  /// Mutation counter bumped whenever files change, used to refresh listings.
  final int revision;

  /// Whether a sharing password is configured on the desk.
  final bool hasPassword;

  /// Creates a [RemoteSharingSnapshot].
  const RemoteSharingSnapshot({
    required this.hasPermission,
    required this.rootPath,
    required this.revision,
    required this.hasPassword,
  });

  /// Empty defaults used before the first snapshot arrives.
  static const RemoteSharingSnapshot empty = RemoteSharingSnapshot(
    hasPermission: false,
    rootPath: '',
    revision: 0,
    hasPassword: false,
  );
}

/// Settings slice as published by the desk.
///
/// Every field is nullable so a desk running an older build never resets
/// remote state it did not send.
class RemoteSettingsSnapshot {
  /// Whether the desk clock uses 24-hour time.
  final bool? is24HourFormat;

  /// Font size used inside task and habit cards.
  final double? cardFontSize;

  /// Whether the desk calendar week starts on Monday.
  final bool? startWeekOnMonday;

  /// Whether the desk checks GitHub for updates automatically.
  final bool? enableAutoUpdateChecks;

  /// GitHub repository slug queried for updates.
  final String? githubRepo;

  /// Lower bound of the desk's clamped text scale range.
  final double? minTextScaleFactor;

  /// Upper bound of the desk's clamped text scale range.
  final double? maxTextScaleFactor;

  /// Root directory configured for LAN file sharing.
  final String? sharingRootPath;

  /// Whether sharing may browse all of device storage.
  final bool? sharingAllowDeviceBrowse;

  /// Whether a sharing password exists (the password itself is never sent).
  final bool? hasSharingPassword;

  /// Creates a [RemoteSettingsSnapshot].
  const RemoteSettingsSnapshot({
    this.is24HourFormat,
    this.cardFontSize,
    this.startWeekOnMonday,
    this.enableAutoUpdateChecks,
    this.githubRepo,
    this.minTextScaleFactor,
    this.maxTextScaleFactor,
    this.sharingRootPath,
    this.sharingAllowDeviceBrowse,
    this.hasSharingPassword,
  });

  /// Merges the present fields onto [base].
  AppSettingsConfig applyTo(AppSettingsConfig base) {
    return base.copyWith(
      is24HourFormat: is24HourFormat,
      cardFontSize: cardFontSize,
      startWeekOnMonday: startWeekOnMonday,
      enableAutoUpdateChecks: enableAutoUpdateChecks,
      githubRepo: githubRepo,
      minTextScaleFactor: minTextScaleFactor,
      maxTextScaleFactor: maxTextScaleFactor,
      sharingRootPath: sharingRootPath,
      sharingAllowDeviceBrowse: sharingAllowDeviceBrowse,
    );
  }
}

/// Calendar slice as published by the desk.
class RemoteCalendarSnapshot {
  /// Day currently highlighted on the desk.
  final DateTime? selectedDate;

  /// First day of the month the desk is showing.
  final DateTime? viewMonth;

  /// All milestones stored on the desk.
  final List<CalendarMilestone>? milestones;

  /// Creates a [RemoteCalendarSnapshot].
  const RemoteCalendarSnapshot({
    this.selectedDate,
    this.viewMonth,
    this.milestones,
  });
}

/// One parsed desk state envelope.
///
/// Slices are nullable so partial/older payloads only update what they carry.
class RemoteSnapshot {
  /// `http://ip:port` of the desk, as reported by the desk.
  final String? serverUrl;

  /// LAN IP address of the desk.
  final String? ipAddress;

  /// Dashboard card sizes.
  final CardLayoutConfig? layout;

  /// Application settings.
  final RemoteSettingsSnapshot? settings;

  /// Desk panel brightness (`0.0..1.0`).
  final double? brightness;

  /// Whether the desk's web-remote connection modal is open.
  final bool? networkModalOpen;

  /// Task list.
  final List<TaskItem>? tasks;

  /// Habit list.
  final List<HabitItem>? habits;

  /// Reminder list.
  final List<ReminderItem>? reminders;

  /// OS notification and exact-alarm permission flags reported by the desk.
  final NotificationPermissionStatus? reminderPermissions;

  /// Whether the envelope carried an `active_alarm` key (even if null).
  final bool hasActiveAlarm;

  /// Currently ringing alarm, or `null` when idle.
  final ActiveAlarmState? activeAlarm;

  /// Calendar slice.
  final RemoteCalendarSnapshot? calendar;

  /// File-sharing metadata.
  final RemoteSharingSnapshot? sharing;

  /// Creates a [RemoteSnapshot].
  const RemoteSnapshot({
    this.serverUrl,
    this.ipAddress,
    this.layout,
    this.settings,
    this.brightness,
    this.networkModalOpen,
    this.tasks,
    this.habits,
    this.reminders,
    this.reminderPermissions,
    this.hasActiveAlarm = false,
    this.activeAlarm,
    this.calendar,
    this.sharing,
  });

  /// Parses a WebSocket/REST envelope, tolerating missing and renamed slices.
  factory RemoteSnapshot.fromJson(Map<String, dynamic> json) {
    final layout = json['layout'];
    final settings = json['settings'];
    final display = json['display'];
    final calendar = json['calendar'];
    final sharing = json['sharing'];

    final hasActiveAlarm =
        json.containsKey('active_alarm') || json.containsKey('activeAlarm');

    return RemoteSnapshot(
      serverUrl: _asString(json['serverUrl'] ?? json['server_url']),
      ipAddress: _asString(json['ipAddress'] ?? json['ip_address']),
      layout: layout is Map
          ? CardLayoutConfig.fromJson(Map<String, dynamic>.from(layout))
          : null,
      settings: settings is Map
          ? _parseSettings(Map<String, dynamic>.from(settings))
          : null,
      brightness: _asDouble(display is Map ? display['brightness'] : null),
      networkModalOpen: _asBool(json['networkModalOpen']),
      tasks: _asTaskList(json['tasks']),
      habits: _asHabitList(json['habits']),
      reminders: _asReminderList(json['reminders']),
      reminderPermissions: _parseReminderPermissions(
        json['reminderPermissions'],
      ),
      hasActiveAlarm: hasActiveAlarm,
      activeAlarm: _parseActiveAlarm(
        json['active_alarm'] ?? json['activeAlarm'],
      ),
      calendar: calendar is Map
          ? _parseCalendar(Map<String, dynamic>.from(calendar))
          : null,
      sharing: sharing is Map
          ? _parseSharing(Map<String, dynamic>.from(sharing))
          : null,
    );
  }

  static RemoteSettingsSnapshot _parseSettings(Map<String, dynamic> json) {
    return RemoteSettingsSnapshot(
      is24HourFormat: _asBool(
        json['is24HourFormat'] ?? json['is_24_hour_format'],
      ),
      cardFontSize: _asDouble(json['cardFontSize'] ?? json['card_font_size']),
      startWeekOnMonday: _asBool(
        json['startWeekOnMonday'] ?? json['start_week_on_monday'],
      ),
      enableAutoUpdateChecks: _asBool(
        json['enableAutoUpdateChecks'] ?? json['enable_auto_update_checks'],
      ),
      githubRepo: _asString(json['githubRepo'] ?? json['github_repo']),
      minTextScaleFactor: _asDouble(
        json['minTextScaleFactor'] ?? json['min_text_scale_factor'],
      ),
      maxTextScaleFactor: _asDouble(
        json['maxTextScaleFactor'] ?? json['max_text_scale_factor'],
      ),
      sharingRootPath: _asString(
        json['sharingRootPath'] ?? json['sharing_root_path'],
      ),
      sharingAllowDeviceBrowse: _asBool(
        json['sharingAllowDeviceBrowse'] ?? json['sharing_allow_device_browse'],
      ),
      hasSharingPassword: _asBool(
        json['hasSharingPassword'] ?? json['has_sharing_password'],
      ),
    );
  }

  static RemoteCalendarSnapshot _parseCalendar(Map<String, dynamic> json) {
    final rawMilestones = json['milestones'];
    return RemoteCalendarSnapshot(
      selectedDate: _asDateTime(json['selectedDate'] ?? json['selected_date']),
      viewMonth: _asDateTime(json['viewMonth'] ?? json['view_month']),
      milestones: rawMilestones is List
          ? rawMilestones
                .whereType<Map>()
                .map(
                  (item) => CalendarMilestone.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : null,
    );
  }

  static RemoteSharingSnapshot _parseSharing(Map<String, dynamic> json) {
    return RemoteSharingSnapshot(
      hasPermission:
          _asBool(json['has_permission'] ?? json['hasPermission']) ?? false,
      rootPath: _asString(json['root_path'] ?? json['rootPath']) ?? '',
      revision: _asInt(json['revision']) ?? 0,
      hasPassword:
          _asBool(json['has_password'] ?? json['hasPassword']) ?? false,
    );
  }

  static NotificationPermissionStatus? _parseReminderPermissions(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    return NotificationPermissionStatus(
      notificationsEnabled:
          _asBool(
            json['notificationsEnabled'] ?? json['notifications_enabled'],
          ) ??
          false,
      exactAlarmsAllowed:
          _asBool(json['exactAlarmsAllowed'] ?? json['exact_alarms_allowed']) ??
          false,
    );
  }

  static ActiveAlarmState? _parseActiveAlarm(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final reminder = json['reminder'];
    if (reminder is! Map) return null;
    return ActiveAlarmState(
      reminder: ReminderItem.fromJson(Map<String, dynamic>.from(reminder)),
      firedAt:
          _asDateTime(json['fired_at'] ?? json['firedAt']) ?? DateTime.now(),
      isPreview: _asBool(json['is_preview'] ?? json['isPreview']) ?? false,
    );
  }

  static List<TaskItem>? _asTaskList(dynamic raw) {
    if (raw is! List) return null;
    return raw
        .whereType<Map>()
        .map((item) => TaskItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static List<HabitItem>? _asHabitList(dynamic raw) {
    if (raw is! List) return null;
    return raw
        .whereType<Map>()
        .map((item) => HabitItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static List<ReminderItem>? _asReminderList(dynamic raw) {
    if (raw is! List) return null;
    return raw
        .whereType<Map>()
        .map((item) => ReminderItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static String? _asString(dynamic raw) {
    if (raw == null) return null;
    final value = raw.toString();
    return value.isEmpty ? null : value;
  }

  static double? _asDouble(dynamic raw) {
    if (raw is num) return raw.toDouble();
    return raw == null ? null : double.tryParse(raw.toString());
  }

  static int? _asInt(dynamic raw) {
    if (raw is num) return raw.toInt();
    return raw == null ? null : int.tryParse(raw.toString());
  }

  static bool? _asBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return null;
  }

  static DateTime? _asDateTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is num) return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    final value = raw.toString().trim();
    return value.isEmpty ? null : DateTime.tryParse(value);
  }
}
