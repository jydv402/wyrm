/// Legacy import location retained for tests; the gateway port now lives with
/// the other service ports so the web graph never touches `lib/native/`.
library;

export 'package:wyrm/services/ports/alarm_audio_gateway.dart';
export 'package:wyrm/services/local/method_channel_alarm_audio_gateway.dart';
