import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/server/server_responses.dart';
import 'package:wyrm/server/server_section.dart';

/// App settings' web remote surface: the settings REST route, the
/// `set_settings` WebSocket command, and the `settings` snapshot slice.
/// Lives beside [appSettingsProvider] in `lib/config/` because settings are
/// consumed by every card feature.
class SettingsServerSection implements ServerSection {
  final AppSettingsConfig Function() getSettings;
  final void Function(bool is24Hour) onSet24HourFormat;
  final void Function(double fontSize)? onSetCardFontSize;
  final void Function(bool startWeekOnMonday)? onSetStartWeekOnMonday;
  final void Function({double? min, double? max})? onSetTextScaleRange;
  final void Function(bool enabled)? onSetAutoUpdateChecks;
  final void Function(String repo)? onSetGithubRepo;
  final void Function(String path)? onSetSharingRootPath;
  final void Function(bool allow)? onSetSharingAllowDeviceBrowse;
  final void Function(String? password)? onSetSharingPassword;

  SettingsServerSection({
    required this.getSettings,
    required this.onSet24HourFormat,
    required this.onSetCardFontSize,
    required this.onSetStartWeekOnMonday,
    this.onSetTextScaleRange,
    this.onSetAutoUpdateChecks,
    this.onSetGithubRepo,
    this.onSetSharingRootPath,
    this.onSetSharingAllowDeviceBrowse,
    this.onSetSharingPassword,
  });

  @override
  void registerRoutes(Router router, ServerRuntime runtime) {
    router.post('/api/settings', (Request request) async {
      try {
        final data = await readJsonBody(request);
        if (_executeSetSettings(data)) {
          return jsonOk();
        }
      } catch (_) {}
      return jsonError('Invalid settings payload');
    });
  }

  @override
  bool handleMessage(Map<String, dynamic> data, ServerRuntime runtime) {
    if ((data['type'] as String?) != 'set_settings') return false;
    return _executeSetSettings(data);
  }

  @override
  Map<String, dynamic>? snapshot() {
    final settings = getSettings();
    return {
      'settings': {
        'is24HourFormat': settings.is24HourFormat,
        'cardFontSize': settings.cardFontSize,
        'startWeekOnMonday': settings.startWeekOnMonday,
        'enableAutoUpdateChecks': settings.enableAutoUpdateChecks,
        'githubRepo': settings.githubRepo,
        'minTextScaleFactor': settings.minTextScaleFactor,
        'maxTextScaleFactor': settings.maxTextScaleFactor,
        'sharingRootPath': settings.sharingRootPath,
        'sharingAllowDeviceBrowse': settings.sharingAllowDeviceBrowse,
        'hasSharingPassword': settings.sharingPassword?.isNotEmpty ?? false,
      },
    };
  }

  /// Parses and applies general application settings.
  ///
  /// `sharingPassword` is write-only: the password itself is never placed in
  /// the snapshot, only [AppSettingsConfig]'s `hasSharingPassword` flag.
  bool _executeSetSettings(Map<String, dynamic> data) {
    bool updated = false;
    if (data.containsKey('is24HourFormat')) {
      onSet24HourFormat(data['is24HourFormat'] as bool);
      updated = true;
    }
    if (data.containsKey('cardFontSize') && onSetCardFontSize != null) {
      onSetCardFontSize!((data['cardFontSize'] as num).toDouble());
      updated = true;
    }
    if (data.containsKey('startWeekOnMonday') &&
        onSetStartWeekOnMonday != null) {
      onSetStartWeekOnMonday!(data['startWeekOnMonday'] as bool);
      updated = true;
    }
    if ((data.containsKey('minTextScaleFactor') ||
            data.containsKey('maxTextScaleFactor')) &&
        onSetTextScaleRange != null) {
      onSetTextScaleRange!(
        min: (data['minTextScaleFactor'] as num?)?.toDouble(),
        max: (data['maxTextScaleFactor'] as num?)?.toDouble(),
      );
      updated = true;
    }
    if (data.containsKey('enableAutoUpdateChecks') &&
        onSetAutoUpdateChecks != null) {
      onSetAutoUpdateChecks!(data['enableAutoUpdateChecks'] as bool);
      updated = true;
    }
    if (data.containsKey('githubRepo') && onSetGithubRepo != null) {
      onSetGithubRepo!(data['githubRepo'].toString());
      updated = true;
    }
    if (data.containsKey('sharingRootPath') && onSetSharingRootPath != null) {
      onSetSharingRootPath!(data['sharingRootPath'].toString());
      updated = true;
    }
    if (data.containsKey('sharingAllowDeviceBrowse') &&
        onSetSharingAllowDeviceBrowse != null) {
      onSetSharingAllowDeviceBrowse!(data['sharingAllowDeviceBrowse'] as bool);
      updated = true;
    }
    final clearsPassword = data['clearSharingPassword'] == true;
    if ((clearsPassword || data.containsKey('sharingPassword')) &&
        onSetSharingPassword != null) {
      onSetSharingPassword!(
        clearsPassword ? null : data['sharingPassword']?.toString(),
      );
      updated = true;
    }
    return updated;
  }
}
