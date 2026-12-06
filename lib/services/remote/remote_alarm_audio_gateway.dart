import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/services/ports/alarm_audio_gateway.dart';

/// [AlarmAudioGateway] that rings and silences the desk's alarm overlay.
///
/// The remote renders the shared full-screen overlay and forwards preview and
/// dismiss intents to the tablet, which owns the chime and wake flags.
class RemoteAlarmAudioGateway implements AlarmAudioGateway {
  /// Creates a [RemoteAlarmAudioGateway] over [store].
  const RemoteAlarmAudioGateway(this.store);

  /// Shared desk mirror used for command dispatch.
  final RemoteDeskStore store;

  @override
  Future<void> startChime() async {
    store.send(const <String, dynamic>{'type': 'preview_alarm'});
  }

  @override
  Future<void> stopChime() async {
    store.send(const <String, dynamic>{'type': 'reminder_dismiss_alarm'});
  }

  @override
  Future<void> setWakeScreen(bool enabled) async {}
}
