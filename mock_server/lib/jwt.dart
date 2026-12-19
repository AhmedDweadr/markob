import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'security.dart';

/// HS256 access tokens. The key is new on every start, so a restart ends
/// every access token and the app refreshes with its refresh token.
class Jwt {
  Jwt(this._now) : _hmac = Hmac(sha256, utf8.encode(randomToken(32)));

  static const lifetime = Duration(minutes: 15);
  static const _issuer = 'markob-mock';
  static const _audience = 'markob-app';

  final DateTime Function() _now;
  final Hmac _hmac;

  String sign(int userId, String sessionId) {
    final issuedAt = _seconds();
    final unsigned =
        '${_encode({'alg': 'HS256', 'typ': 'JWT'})}.'
        '${_encode({'iss': _issuer, 'aud': _audience, 'sub': '$userId', 'sid': sessionId, 'iat': issuedAt, 'exp': issuedAt + lifetime.inSeconds})}';
    return '$unsigned.${_signature(unsigned)}';
  }

  /// The claims of a valid token, or null.
  ({int userId, String sessionId})? verify(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      // Only our own algorithm: never `none`, never one the token picks.
      if (_decode(parts[0]) case {'alg': 'HS256'}) {
        final expected = utf8.encode(_signature('${parts[0]}.${parts[1]}'));
        if (!constantTimeEquals(expected, utf8.encode(parts[2]))) return null;
        if (_decode(parts[1]) case {
          'iss': _issuer,
          'aud': _audience,
          'sub': String sub,
          'sid': String sid,
          'exp': int exp,
        } when _seconds() < exp) {
          return (userId: int.parse(sub), sessionId: sid);
        }
      }
    } on FormatException {
      // Not base64, not JSON, or not a number: an invalid token.
    }
    return null;
  }

  String _signature(String unsigned) =>
      _base64(_hmac.convert(utf8.encode(unsigned)).bytes);

  int _seconds() => _now().millisecondsSinceEpoch ~/ 1000;

  static String _encode(Map<String, Object> json) =>
      _base64(utf8.encode(jsonEncode(json)));

  static Object? _decode(String part) =>
      jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(part))));

  static String _base64(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}
