import 'dart:io';

export 'package:wyrm/features/sharing/sharing_entry.dart';

/// Resolved file descriptor ready for streaming HTTP or native opens.
class SharingReadTarget {
  /// Backing file handle on disk.
  final File file;

  /// Exact byte length of [file].
  final int sizeBytes;

  /// Inferred MIME type.
  final String mimeType;

  /// File base name.
  final String name;

  /// Creates a [SharingReadTarget].
  const SharingReadTarget({
    required this.file,
    required this.sizeBytes,
    required this.mimeType,
    required this.name,
  });
}

/// Typed failure hierarchy for sharing filesystem operations.
sealed class SharingFailure {
  /// Human-readable error summary safe to surface in UI or HTTP errors.
  final String message;

  const SharingFailure(this.message);
}

/// Storage permission (`MANAGE_EXTERNAL_STORAGE`) has not been granted.
final class SharingPermissionDenied extends SharingFailure {
  const SharingPermissionDenied([
    super.message = 'All Files Access permission is required.',
  ]);
}

/// Path attempted to escape the configured sharing root.
final class SharingPathTraversal extends SharingFailure {
  const SharingPathTraversal([
    super.message = 'Access outside the shared root is blocked.',
  ]);
}

/// Target file or directory does not exist.
final class SharingNotFound extends SharingFailure {
  const SharingNotFound([super.message = 'File or folder not found.']);
}

/// Destination entry already exists (e.g. mkdir / rename / move collision).
final class SharingAlreadyExists extends SharingFailure {
  const SharingAlreadyExists([
    super.message = 'An entry with that name already exists.',
  ]);
}

/// Supplied file or folder name is empty or contains illegal characters.
final class SharingInvalidName extends SharingFailure {
  const SharingInvalidName([super.message = 'Invalid file or folder name.']);
}

/// Unexpected local filesystem I/O failure.
final class SharingIoError extends SharingFailure {
  const SharingIoError(super.message);
}

/// Typed outcome wrapper returned across sharing service boundaries.
sealed class SharingResult<T> {
  const SharingResult();
}

/// Successful sharing operation result carrying [value].
final class SharingSuccess<T> extends SharingResult<T> {
  final T value;
  const SharingSuccess(this.value);
}

/// Failed sharing operation result carrying a typed [failure].
final class SharingError<T> extends SharingResult<T> {
  final SharingFailure failure;
  const SharingError(this.failure);
}
