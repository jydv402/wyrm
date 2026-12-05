import 'package:wyrm/services/ports/alarm_audio_gateway.dart';

/// Web builds have no alarm audio; the remote forwards previews to the desk.
AlarmAudioGateway createAlarmAudioGateway() => const NoopAlarmAudioGateway();
