import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wyrm/services/ports/alarm_audio_gateway.dart';

/// Builds the Android host-backed alarm gateway.
AlarmAudioGateway createAlarmAudioGateway() =>
    const MethodChannelAlarmAudioGateway();

/// Live [AlarmAudioGateway] backed by the `wyrm_desk/alarm` [MethodChannel].
///
/// Desktop and unit-test targets without a native handler catch
/// [MissingPluginException] and unsupported platform errors gracefully.
final class MethodChannelAlarmAudioGateway implements AlarmAudioGateway {
  /// Creates a [MethodChannelAlarmAudioGateway].
  const MethodChannelAlarmAudioGateway();

  /// Method channel implemented by the Android host activity.
  static const MethodChannel channel = MethodChannel('wyrm_desk/alarm');

  @override
  Future<void> startChime() => _invoke<bool>('startAlarmChime');

  @override
  Future<void> stopChime() => _invoke<void>('stopAlarmChime');

  @override
  Future<void> setWakeScreen(bool enabled) =>
      _invoke<void>('setWakeScreen', enabled);

  Future<void> _invoke<T>(String method, [Object? arguments]) async {
    try {
      await channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      if (kDebugMode) {
        debugPrint(
          '[AlarmAudioGateway] no native handler for "${channel.name}" '
          '($method) - expected on desktop/test targets.',
        );
      }
    } on PlatformException catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[AlarmAudioGateway] platform error calling "$method": '
          '${error.message ?? error.code}',
        );
      }
    } on UnsupportedError catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[AlarmAudioGateway] unsupported target calling "$method": $error',
        );
      }
    }
  }
}
