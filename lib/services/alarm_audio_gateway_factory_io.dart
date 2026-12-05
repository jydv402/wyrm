import 'package:wyrm/services/local/method_channel_alarm_audio_gateway.dart';
import 'package:wyrm/services/ports/alarm_audio_gateway.dart';

/// Builds the Android host-backed alarm gateway.
AlarmAudioGateway createAlarmAudioGateway() =>
    const MethodChannelAlarmAudioGateway();
