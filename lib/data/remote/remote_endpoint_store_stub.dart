/// Loads the desk endpoint the remote should connect to.
///
/// The wasm remote is always served from the desk itself, so its own origin is
/// the only possible endpoint and no persistence is needed.
Future<Uri?> loadRemoteEndpoint() async {
  final base = Uri.base;
  if (!base.hasScheme || (base.scheme != 'http' && base.scheme != 'https')) {
    return null;
  }
  return Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
  );
}

/// Keeps the web remote pinned to its own origin; saving is a no-op.
Future<void> saveRemoteEndpoint(Uri endpoint) async {}
