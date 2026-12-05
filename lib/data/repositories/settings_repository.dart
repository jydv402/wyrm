import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/ports/settings_repository.dart';
import 'package:wyrm/data/repositories/default_repositories.dart';

export 'package:wyrm/data/ports/settings_repository.dart';

/// Provider exposing the [SettingsRepository] for the active app role.
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => createDefaultSettingsRepository(),
);
