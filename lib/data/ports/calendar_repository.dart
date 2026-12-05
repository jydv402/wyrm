import 'package:wyrm/features/calendar/calendar_model.dart';

/// Single write path and data source for calendar milestones.
///
/// Implemented by the desk against local storage and by the remote against the
/// desk's WebSocket command channel.
abstract interface class CalendarRepository {
  /// Loads all stored calendar milestones.
  Future<List<CalendarMilestone>> loadMilestones();

  /// Persists the updated list of calendar milestones.
  Future<void> saveMilestones(List<CalendarMilestone> milestones);
}
