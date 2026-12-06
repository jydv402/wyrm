import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/data/ports/settings_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';

/// [SettingsRepository] backed by the desk's live snapshot and command channel.
///
/// Only changed fields are published, so two remotes editing different
/// settings never overwrite each other with stale values.
class RemoteSettingsRepository implements SettingsRepository {
  /// Creates a [RemoteSettingsRepository] over [store].
  const RemoteSettingsRepository(this.store);

  /// Shared desk mirror this repository reads from and updates.
  final RemoteDeskStore store;

  @override
  Future<AppSettingsConfig> loadSettings() async => store.settings;

  @override
  Future<void> saveSettings(AppSettingsConfig config) async {
    final previous = store.settings;
    final payload = <String, dynamic>{
      if (previous.is24HourFormat != config.is24HourFormat)
        'is24HourFormat': config.is24HourFormat,
      if (previous.cardFontSize != config.cardFontSize)
        'cardFontSize': config.cardFontSize,
      if (previous.startWeekOnMonday != config.startWeekOnMonday)
        'startWeekOnMonday': config.startWeekOnMonday,
      if (previous.enableAutoUpdateChecks != config.enableAutoUpdateChecks)
        'enableAutoUpdateChecks': config.enableAutoUpdateChecks,
      if (previous.githubRepo != config.githubRepo)
        'githubRepo': config.githubRepo,
      if (previous.minTextScaleFactor != config.minTextScaleFactor)
        'minTextScaleFactor': config.minTextScaleFactor,
      if (previous.maxTextScaleFactor != config.maxTextScaleFactor)
        'maxTextScaleFactor': config.maxTextScaleFactor,
      if (previous.sharingRootPath != config.sharingRootPath)
        'sharingRootPath': config.sharingRootPath,
      if (previous.sharingAllowDeviceBrowse != config.sharingAllowDeviceBrowse)
        'sharingAllowDeviceBrowse': config.sharingAllowDeviceBrowse,
      if (previous.sharingPassword != config.sharingPassword)
        ..._passwordPayload(config.sharingPassword),
    };

    if (payload.isNotEmpty) {
      store.send({'type': 'set_settings', ...payload});
    }
    store.settings = config;
  }

  static Map<String, dynamic> _passwordPayload(String? password) {
    return password == null || password.isEmpty
        ? {'clearSharingPassword': true}
        : {'sharingPassword': password};
  }
}
