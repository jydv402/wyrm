import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/services/alarm_audio_gateway_factory.dart';

/// Platform boundary for native alarm chime playback and wake-screen window
/// flags.
///
/// The desk implements this against the Android host; the remote forwards the
/// chime to the desk so a preview rings the tablet.
abstract interface class AlarmAudioGateway {
  /// Starts looping the alarm chime and gentle vibration pulse.
  Future<void> startChime();

  /// Stops active alarm chime playback and vibration, clearing keep-screen-on.
  Future<void> stopChime();

  /// Enables or clears lock-screen visibility and wake-screen flags.
  Future<void> setWakeScreen(bool enabled);
}

/// Inert [AlarmAudioGateway] for web builds and tests without a native host.
final class NoopAlarmAudioGateway implements AlarmAudioGateway {
  /// Creates a [NoopAlarmAudioGateway].
  const NoopAlarmAudioGateway();

  @override
  Future<void> startChime() async {}

  @override
  Future<void> stopChime() async {}

  @override
  Future<void> setWakeScreen(bool enabled) async {}
}

/// In-memory [AlarmAudioGateway] test double recording playback and wake state.
final class FakeAlarmAudioGateway implements AlarmAudioGateway {
  /// Creates a [FakeAlarmAudioGateway].
  FakeAlarmAudioGateway();

  /// Whether the chime is currently playing.
  bool isPlaying = false;

  /// Whether wake-screen flags are enabled.
  bool wakeScreenEnabled = false;

  /// Number of times [startChime] ran.
  int startCount = 0;

  /// Number of times [stopChime] ran.
  int stopCount = 0;

  @override
  Future<void> startChime() async {
    isPlaying = true;
    startCount++;
  }

  @override
  Future<void> stopChime() async {
    isPlaying = false;
    stopCount++;
  }

  @override
  Future<void> setWakeScreen(bool enabled) async {
    wakeScreenEnabled = enabled;
  }
}

/// Provider exposing the active [AlarmAudioGateway].
final alarmAudioGatewayProvider = Provider<AlarmAudioGateway>(
  (ref) => createAlarmAudioGateway(),
);
