{{flutter_js}}
{{flutter_build_config}}

// The desk serves this app over plain LAN http, which is not a secure context:
// cross-origin isolation (and therefore threaded skwasm) is unavailable, and
// every engine resource must come from the tablet, never a CDN.
_flutter.loader.load({
  config: {
    useLocalCanvasKit: true,
    canvasKitBaseUrl: 'canvaskit',
    forceSingleThreadedSkwasm: true,
    suppressMultithreadingWarning: true,
    canvasKitVariant: 'full',
  },
});
