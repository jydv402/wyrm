{{flutter_js}}
{{flutter_build_config}}

// The desk serves this app over plain LAN http, which is not a secure context:
// cross-origin isolation (and therefore threaded skwasm) is unavailable.
_flutter.loader.load({
  config: {
    forceSingleThreadedSkwasm: true,
    suppressMultithreadingWarning: true,
  },
});
