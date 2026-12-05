import 'package:wyrm/config/app_settings_state.dart';

/// Single write path and data source for application settings.
abstract interface class SettingsRepository {
  /// Loads the application settings configuration.
  Future<AppSettingsConfig> loadSettings();

  /// Persists the updated application settings configuration.
  Future<void> saveSettings(AppSettingsConfig config);
}
