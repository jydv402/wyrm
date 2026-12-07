# Remote web bundle

This directory holds the compiled Flutter web remote that the desk app serves
over the LAN at `/`. It is generated, not hand-edited.

Regenerate it whenever remote code changes:

```sh
dart run tool/build_remote_web.dart
```

The tool runs `flutter build web --wasm --web-content-hash ...` for
`lib/main_remote.dart`, trims assets the remote never renders (card
photography, debug symbols, unused CanvasKit variants, the italic font), and
copies the result here. The release workflow rebuilds it before packaging the
APK, so a stale bundle cannot ship.

The legacy Vue remote stays in `assets/web/` and is served from `/legacy/`.
