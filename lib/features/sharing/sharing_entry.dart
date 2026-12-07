/// Sort criteria for directory listings in local file sharing.
enum SharingSortField { name, modified, size }

/// Immutable representation of a file or directory inside a shared root.
///
/// Pure data: shared by the desk filesystem browser and the remote REST browser.
class SharedFileEntry {
  /// Entry base name (e.g. `notes.txt` or `Photos`).
  final String name;

  /// Relative path from the active sharing root using `/` separators.
  final String relativePath;

  /// Whether this entry is a directory.
  final bool isDirectory;

  /// File size in bytes (`0` for directories).
  final int sizeBytes;

  /// Last modification timestamp in UTC.
  final DateTime modifiedAtUtc;

  /// Inferred MIME type (`inode/directory` for directories).
  final String mimeType;

  /// Creates an immutable [SharedFileEntry].
  const SharedFileEntry({
    required this.name,
    required this.relativePath,
    required this.isDirectory,
    required this.sizeBytes,
    required this.modifiedAtUtc,
    required this.mimeType,
  });

  /// Serializes this entry for REST API JSON responses.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'relative_path': relativePath,
    'is_directory': isDirectory,
    'size_bytes': sizeBytes,
    'modified_at_utc': modifiedAtUtc.toUtc().toIso8601String(),
    'mime_type': mimeType,
  };

  /// Deserializes an entry from a JSON map.
  factory SharedFileEntry.fromJson(Map<String, dynamic> json) {
    return SharedFileEntry(
      name: json['name'] as String? ?? '',
      relativePath: json['relative_path'] as String? ?? '',
      isDirectory: json['is_directory'] as bool? ?? false,
      sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      modifiedAtUtc:
          DateTime.tryParse(json['modified_at_utc'] as String? ?? '')
              ?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      mimeType: json['mime_type'] as String? ?? 'application/octet-stream',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SharedFileEntry &&
          name == other.name &&
          relativePath == other.relativePath &&
          isDirectory == other.isDirectory &&
          sizeBytes == other.sizeBytes &&
          modifiedAtUtc == other.modifiedAtUtc &&
          mimeType == other.mimeType;

  @override
  int get hashCode => Object.hash(
    name,
    relativePath,
    isDirectory,
    sizeBytes,
    modifiedAtUtc,
    mimeType,
  );
}
