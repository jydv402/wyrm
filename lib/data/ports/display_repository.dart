/// Single write path and data source for the tablet's panel brightness.
///
/// Works in brightness units rather than a state object so the port never has
/// to import the feature state that depends on it.
abstract interface class DisplayRepository {
  /// Loads the persisted brightness, or `null` when nothing was stored yet.
  Future<double?> loadBrightness();

  /// Persists [brightness] (clamped by the caller to `0.0..1.0`).
  Future<void> saveBrightness(double brightness);
}
