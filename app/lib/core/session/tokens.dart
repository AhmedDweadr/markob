import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Tokens {
  const Tokens({required this.access, required this.refresh});

  final String access;
  final String refresh;
}

abstract interface class TokenStore {
  Future<Tokens?> read();
  Future<void> save(Tokens tokens);
  Future<void> clear();

  /// Saves [next] only if the session still holds [refresh], so a refresh
  /// that finishes after sign out cannot bring the tokens back.
  Future<bool> replace(String refresh, Tokens next);
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;
  Future<void> _last = Future.value();

  // One value, so a crash cannot leave a new access token with an old
  // refresh token.
  static const _key = 'auth_tokens';

  /// Runs storage operations one after another.
  Future<T> _locked<T>(Future<T> Function() operation) {
    final result = _last.then((_) => operation());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<Tokens?> _read() async {
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    final json = jsonDecode(value) as Map<String, dynamic>;
    return Tokens(
      access: json['access'] as String,
      refresh: json['refresh'] as String,
    );
  }

  Future<void> _write(Tokens tokens) => _storage.write(
    key: _key,
    value: jsonEncode({'access': tokens.access, 'refresh': tokens.refresh}),
  );

  @override
  Future<Tokens?> read() => _locked(_read);

  @override
  Future<void> save(Tokens tokens) => _locked(() => _write(tokens));

  @override
  Future<void> clear() => _locked(() => _storage.delete(key: _key));

  @override
  Future<bool> replace(String refresh, Tokens next) => _locked(() async {
    if ((await _read())?.refresh != refresh) return false;
    await _write(next);
    return true;
  });
}
