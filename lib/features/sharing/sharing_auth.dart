import 'dart:math';

/// Password and session-token authenticator for LAN file sharing endpoints.
///
/// The password is fixed by the user on the tablet when storage sharing is
/// configured. An empty password keeps sharing locked. Changing the password
/// immediately revokes every active session token.
class SharingAuthService {
  /// Minimum length required when the user sets a sharing password.
  static const int minPasswordLength = 6;

  final Random _random = Random.secure();
  final Set<String> _activeTokens = <String>{};
  String _password = '';

  /// Creates a locked [SharingAuthService], optionally seeded with [password].
  SharingAuthService({String? password}) {
    setPassword(password);
  }

  /// The user-defined password required to unlock the Web Remote.
  String get password => _password;

  /// Whether a sharing password has been configured.
  bool get hasPassword => _password.isNotEmpty;

  /// Applies [password] (empty clears it) and revokes tokens when it changes.
  void setPassword(String? password) {
    final trimmed = password?.trim() ?? '';
    final normalized = trimmed.isEmpty ? '' : trimmed;
    if (normalized == _password) return;
    _password = normalized;
    revokeAllTokens();
  }

  /// Verifies [candidate] and issues a bearer token on match, or `null` when
  /// sharing is locked or the password is wrong.
  String? authenticate(String candidate) {
    if (!hasPassword) return null;
    if (!_constantTimeEquals(candidate.trim(), _password)) return null;
    final token = _generateToken();
    _activeTokens.add(token);
    return token;
  }

  /// Validates an incoming `X-Sharing-Token` header or `?token=` value.
  bool isValidToken(String? token) {
    if (token == null || token.isEmpty) return false;
    var matched = false;
    for (final active in _activeTokens) {
      if (_constantTimeEquals(token, active)) matched = true;
    }
    return matched;
  }

  /// Invalidates every active session and QR download token.
  void revokeAllTokens() => _activeTokens.clear();

  String _generateToken() {
    final buffer = StringBuffer();
    for (var i = 0; i < 32; i++) {
      buffer.write(_random.nextInt(16).toRadixString(16));
    }
    return buffer.toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
