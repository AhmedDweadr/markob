import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

// A real backend uses Argon2id. PBKDF2 is used here because package:crypto
// has everything it needs.
const _iterations = 10000;

final _random = Random.secure();

/// Stored as `iterations:salt:hash`, so the cost can be raised later
/// without breaking old hashes.
String hashPassword(String password) {
  final salt = _randomBytes(16);
  final hash = _pbkdf2(password, salt, _iterations);
  return '$_iterations:${base64Url.encode(salt)}:${base64Url.encode(hash)}';
}

bool verifyPassword(String password, String stored) {
  final [iterations, salt, hash] = stored.split(':');
  final actual = _pbkdf2(
    password,
    base64Url.decode(salt),
    int.parse(iterations),
  );
  return constantTimeEquals(actual, base64Url.decode(hash));
}

/// Checked for unknown numbers, so they take as long as a wrong password.
final dummyHash = hashPassword(randomToken(16));

/// Random bytes as base64url without padding.
String randomToken(int bytes) =>
    base64Url.encode(_randomBytes(bytes)).replaceAll('=', '');

/// Refresh tokens are stored only as this hash: a leaked file holds no
/// usable token.
String tokenHash(String token) => sha256.convert(utf8.encode(token)).toString();

/// Takes the same time wherever the first difference is, so the time of a
/// reply does not reveal how much of a guess was right.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

List<int> _randomBytes(int count) =>
    List.generate(count, (_) => _random.nextInt(256));

/// PBKDF2-HMAC-SHA256 with a single block: 32 bytes, the size of SHA-256.
List<int> _pbkdf2(String password, List<int> salt, int iterations) {
  final hmac = Hmac(sha256, utf8.encode(password));
  var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final result = List.of(block);
  for (var i = 1; i < iterations; i++) {
    block = hmac.convert(block).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= block[j];
    }
  }
  return result;
}
