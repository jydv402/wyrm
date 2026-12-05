import 'package:wyrm/data/app_database.dart';
import 'package:wyrm/data/ports/calendar_repository.dart';
import 'package:wyrm/features/calendar/calendar_model.dart';

/// Local-storage [CalendarRepository] backed by the JSON document database.
class LocalCalendarRepository implements CalendarRepository {
  /// Creates a [LocalCalendarRepository].
  const LocalCalendarRepository();

  @override
  Future<List<CalendarMilestone>> loadMilestones() async {
    final raw = await AppDatabase.readSection('calendar');
    return raw is List
        ? raw
              .whereType<Map<String, dynamic>>()
              .map(CalendarMilestone.fromJson)
              .toList()
        : <CalendarMilestone>[];
  }

  @override
  Future<void> saveMilestones(List<CalendarMilestone> milestones) async {
    await AppDatabase.writeSection(
      'calendar',
      milestones.map((m) => m.toJson()).toList(),
    );
  }
}
