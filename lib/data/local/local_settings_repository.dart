import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/data/app_database.dart';
import 'package:wyrm/data/ports/settings_repository.dart';

/// Local-storage [SettingsRepository] backed by the JSON document database.
class LocalSettingsRepository implements SettingsRepository {
  /// Creates a [LocalSettingsRepository].
  const LocalSettingsRepository();

  @override
  Future<AppSettingsConfig> loadSettings() async {
    final raw = await AppDatabase.readSection('settings');
    return raw is Map<String, dynamic>
        ? AppSettingsConfig.fromJson(raw)
        : const AppSettingsConfig();
  }

  @override
  Future<void> saveSettings(AppSettingsConfig config) async {
    await AppDatabase.writeSection('settings', config.toJson());
  }
}
