import 'dart:convert';

/// Pure validation of a WYRM backup document.
///
/// Lives outside the disk-backed database so the web and native remotes can
/// reject a wrong file before sending it to the desk, without importing
/// `dart:io`.
abstract final class BackupFormat {
  /// Section keys that mark a JSON object as a real database payload. Each key
  /// maps 1:1 to a feature-owned section.
  static const Set<String> knownSectionKeys = {
    'layout',
    'settings',
    'tasks',
    'habits',
    'calendar',
    'reminders',
    'display',
  };

  /// Whether [rawJson] is a JSON object carrying at least one known section
  /// key, so an unrelated JSON file is rejected before it can replace the DB.
  static bool isBackupJson(String rawJson) => decode(rawJson) != null;

  /// The decoded backup document, or `null` when [rawJson] is not a backup.
  static Map<String, dynamic>? decode(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic> &&
          decoded.keys.any(knownSectionKeys.contains)) {
        return decoded;
      }
    } catch (_) {
      // Not JSON: not a backup.
    }
    return null;
  }
}
