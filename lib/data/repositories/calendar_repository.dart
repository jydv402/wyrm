import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/ports/calendar_repository.dart';
import 'package:wyrm/data/repositories/default_repositories.dart';

export 'package:wyrm/data/ports/calendar_repository.dart';

/// Provider exposing the [CalendarRepository] for the active app role.
final calendarRepositoryProvider = Provider<CalendarRepository>(
  (ref) => createDefaultCalendarRepository(),
);
