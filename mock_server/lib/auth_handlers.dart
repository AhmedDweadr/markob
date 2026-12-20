import 'dart:convert';
import 'dart:io';

import 'jwt.dart';
import 'rate_limit.dart';
import 'security.dart';
import 'store.dart';

typedef Json = Map<String, dynamic>;
typedef Reply = (int status, Object? body);

const termsVersion = '2026-12-01';
const _refreshLifetime = Duration(days: 30);
const _graceWindow = Duration(seconds: 30);

/// Starts the server. Tests pass port 0 for a free port, and a [clock] they
/// can move forward.
Future<HttpServer> serve({
  required File dataFile,
  int port = 4011,
  DateTime Function() clock = DateTime.now,
}) async {
  final handlers = AuthHandlers(Store.open(dataFile), clock);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  server.listen(handlers.handle);
  return server;
}

/// An answer in the contract's `Error` shape.
class ApiError implements Exception {
  const ApiError(
    this.status,
    this.code,
    this.message, {
    this.extra = const {},
    this.retryAfter,
  });

  final int status;
  final String code;
  final String message;
  final Json extra;
  final int? retryAfter;
}

const _suspended = ApiError(
  403,
  'ACCOUNT_SUSPENDED',
  'This account is suspended. Contact support.',
);
const _invalidRefresh = ApiError(
  401,
  'INVALID_REFRESH_TOKEN',
  'Session ended. Sign in again.',
);

class AuthHandlers {
  AuthHandlers(this._store, this._now)
    : _jwt = Jwt(_now),
      _limit = RateLimit(_now);

  final Store _store;
  final DateTime Function() _now;
  final Jwt _jwt;
  final RateLimit _limit;

  /// The reply to each recent rotation, by the hash of the old token. Kept
  /// in memory only, because it holds a refresh token in plain text.
  final _rotations = <String, ({DateTime until, Json reply})>{};

  Future<void> handle(HttpRequest request) async {
    final response = request.response;
    try {
      final (status, body) = await _route(request);
      _write(response, status, body);
    } on ApiError catch (e) {
      if (e.retryAfter case final seconds?) {
        response.headers.set(HttpHeaders.retryAfterHeader, seconds);
      }
      _write(response, e.status, {
        'code': e.code,
        'message': e.message,
        ...e.extra,
      });
    } catch (e, stack) {
      stderr.writeln('$e\n$stack');
      _write(response, 500, {
        'code': 'INTERNAL_ERROR',
        'message': 'Unexpected server error.',
      });
    }
    await response.close();
  }

  Future<Reply> _route(HttpRequest request) async {
    final handler = switch ('${request.method} ${request.uri.path}') {
      'POST /auth/register/customer' => _registerCustomer,
      'POST /auth/register/company' => _registerCompany,
      'POST /auth/register/company/resubmit' => _resubmit,
      'POST /auth/login' => _login,
      'POST /auth/refresh' => _refresh,
      'POST /auth/logout' => _logout,
      'GET /auth/me' => _me,
      'PUT /auth/password' => _changePassword,
      'DELETE /auth/account' => _deleteAccount,
      'GET /governorates' => _governorates,
      _ => throw const ApiError(404, 'NOT_FOUND', 'No such endpoint.'),
    };
    final body = request.method == 'GET'
        ? const <String, dynamic>{}
        : await _readJson(request);
    return handler(request, body);
  }

  Reply _registerCustomer(HttpRequest _, Json body) {
    final fields = _Fields(body);
    final name = fields.text('full_name', min: 2, max: 150);
    final phone = fields.phone('mobile_number');
    final password = fields.newPassword('password');
    fields.terms();
    final device = fields.optional('device_name', max: 80);
    fields.done();
    _ensureFree(phone);

    final user = _store.addUser({
      'full_name': name,
      'mobile_number': phone,
      'password_hash': hashPassword(password),
      'role': 'CUSTOMER',
      'status': 'ACTIVE',
      'company_id': null,
      'terms_version': termsVersion,
      'terms_accepted_at': _iso(_now()),
    });
    final session = _startSession(user, randomToken(16), device);
    _store.save();
    return (201, session);
  }

  Reply _registerCompany(HttpRequest _, Json body) {
    final fields = _Fields(body);
    final name = fields.text('full_name', min: 2, max: 150);
    final phone = fields.phone('mobile_number');
    final password = fields.newPassword('password');
    final details = fields.company();
    fields.terms();
    fields.done();
    _ensureFree(phone);

    final company = _store.addCompany({
      ...details,
      'status': 'PENDING',
      'rejection_reason': null,
    });
    _store.addUser({
      'full_name': name,
      'mobile_number': phone,
      'password_hash': hashPassword(password),
      'role': 'COMPANY_ADMIN',
      'status': 'ACTIVE',
      'company_id': company['id'],
      'terms_version': termsVersion,
      'terms_accepted_at': _iso(_now()),
    });
    _store.save();
    return (202, {'application_status': 'PENDING'});
  }

  Reply _resubmit(HttpRequest _, Json body) {
    final fields = _Fields(body);
    final phone = fields.phone('mobile_number');
    final password = fields.text('password', max: 128);
    final details = fields.company();
    fields.done();

    // The password comes first, so a stranger learns nothing about the
    // state of the application.
    final user = _checkPassword(phone, password);
    final company = _companyOf(user);
    if (company == null || company['status'] != 'REJECTED') {
      throw const ApiError(
        409,
        'APPLICATION_NOT_REJECTED',
        'This application cannot be resent.',
      );
    }
    company
      ..addAll(details)
      ..['status'] = 'PENDING'
      ..['rejection_reason'] = null;
    _store.save();
    return (202, {'application_status': 'PENDING'});
  }

  Reply _login(HttpRequest _, Json body) {
    final fields = _Fields(body);
    final phone = fields.phone('mobile_number');
    // Not checked against R15, so passwords made under an older rule work.
    final password = fields.text('password', max: 128);
    final device = fields.optional('device_name', max: 80);
    fields.done();

    final user = _checkPassword(phone, password);
    if (user['status'] == 'SUSPENDED') throw _suspended;
    if (user['role'] == 'DRIVER') {
      throw const ApiError(
        403,
        'ROLE_NOT_SUPPORTED',
        'This account cannot use the app.',
      );
    }
    final company = _companyOf(user);
    switch (company?['status']) {
      case 'PENDING':
        throw const ApiError(
          403,
          'APPLICATION_PENDING',
          'Your application is under review.',
        );
      case 'REJECTED':
        throw ApiError(
          403,
          'APPLICATION_REJECTED',
          'Your application was rejected.',
          extra: {'rejection_reason': company!['rejection_reason']},
        );
    }
    final session = _startSession(user, randomToken(16), device);
    _store.save();
    return (200, session);
  }

  Reply _refresh(HttpRequest _, Json body) {
    final fields = _Fields(body);
    final token = fields.text('refresh_token', max: 512);
    fields.done();

    final hash = tokenHash(token);
    final row = _store.refreshToken(hash);
    if (row == null || !_now().isBefore(DateTime.parse(row['expires_at']))) {
      throw _invalidRefresh;
    }
    final user = _store.userById(row['user_id'])!;
    if (user['status'] == 'SUSPENDED') throw _suspended;

    _rotations.removeWhere((_, rotation) => !_now().isBefore(rotation.until));
    if (row['replaced_by'] case final String next) {
      final rotation = _rotations[hash];
      if (rotation != null && _store.refreshToken(next)!['revoked'] == false) {
        // The reply to this token was probably lost: send it again.
        return (200, rotation.reply);
      }
      // A used token came back: it was probably copied, so this device's
      // session ends for both the thief and the owner.
      _revokeTokens((t) => t['session_id'] == row['session_id']);
      _store.save();
      throw _invalidRefresh;
    }
    if (row['revoked'] == true) throw _invalidRefresh;

    final reply = _startSession(user, row['session_id'], row['device_name']);
    row
      ..['revoked'] = true
      ..['replaced_by'] = tokenHash(reply['refresh_token']);
    _rotations[hash] = (until: _now().add(_graceWindow), reply: reply);
    _store.save();
    return (200, reply);
  }

  /// Public: the refresh token in the body is the credential.
  Reply _logout(HttpRequest _, Json body) {
    final fields = _Fields(body);
    final token = fields.text('refresh_token', max: 512);
    fields.done();

    final row = _store.refreshToken(tokenHash(token));
    if (row != null) {
      _revokeTokens((t) => t['session_id'] == row['session_id']);
      _store.save();
    }
    return (204, null);
  }

  Reply _me(HttpRequest request, Json _) {
    final (user, _) = _authenticate(request);
    return (200, _publicUser(user));
  }

  Reply _governorates(HttpRequest request, Json _) {
    _authenticate(request);
    final lang = request.headers.value('accept-language') == 'en' ? 'en' : 'ar';
    List<Json> sorted(Iterable<Json> items) =>
        items.toList()
          ..sort((a, b) => (a['name'] as String).compareTo(b['name']));
    return (
      200,
      sorted(
        _store.governorates.map(
          (g) => {
            'id': g['id'],
            'name': g['governorate_name_$lang'],
            'centers': sorted(
              _store.centers
                  .where((c) => c['governorate_id'] == g['id'])
                  .map((c) => {'id': c['id'], 'name': c['center_name_$lang']}),
            ),
          },
        ),
      ),
    );
  }

  Reply _changePassword(HttpRequest request, Json body) {
    final (user, sessionId) = _authenticate(request);
    final fields = _Fields(body);
    final current = fields.text('current_password', max: 128);
    final next = fields.newPassword('new_password');
    fields.done();

    _verifyOwnPassword(
      user,
      current,
      const ApiError(
        422,
        'WRONG_CURRENT_PASSWORD',
        'The current password is wrong.',
      ),
    );
    user['password_hash'] = hashPassword(next);
    // Other devices may be the reason for the change, so they sign out.
    _revokeTokens(
      (t) => t['user_id'] == user['id'] && t['session_id'] != sessionId,
    );
    _store.save();
    return (204, null);
  }

  Reply _deleteAccount(HttpRequest request, Json body) {
    // The contract has no 403 here: a suspended user may still delete.
    final (user, _) = _authenticate(request, allowSuspended: true);
    final fields = _Fields(body);
    final password = fields.text('password', max: 128);
    fields.done();

    _verifyOwnPassword(
      user,
      password,
      const ApiError(422, 'WRONG_PASSWORD', 'The password is wrong.'),
    );
    // The row stays for old bookings (R23); the personal data goes, and
    // the number is free to register again.
    user
      ..['status'] = 'DELETED'
      ..['full_name'] = null
      ..['mobile_number'] = null
      ..['password_hash'] = null
      ..['deleted_at'] = _iso(_now());
    _revokeTokens((t) => t['user_id'] == user['id']);
    _store.save();
    return (204, null);
  }

  /// Role and status come from the store on every request (R16), not from
  /// the token.
  (Row, String) _authenticate(
    HttpRequest request, {
    bool allowSuspended = false,
  }) {
    final header = request.headers.value(HttpHeaders.authorizationHeader);
    final claims = header != null && header.startsWith('Bearer ')
        ? _jwt.verify(header.substring('Bearer '.length))
        : null;
    final user = claims == null ? null : _store.userById(claims.userId);
    if (claims == null || user == null || user['status'] == 'DELETED') {
      throw const ApiError(401, 'UNAUTHENTICATED', 'Session expired.');
    }
    if (!allowSuspended && user['status'] == 'SUSPENDED') throw _suspended;
    return (user, claims.sessionId);
  }

  /// For login and resubmit. Wrong number and wrong password give the same
  /// answer in the same time.
  Row _checkPassword(String phone, String password) {
    _throwIfLimited(phone);
    final user = _store.userByPhone(phone);
    final matches = verifyPassword(
      password,
      user?['password_hash'] ?? dummyHash,
    );
    if (user == null || !matches) {
      _limit.fail(phone);
      throw const ApiError(
        401,
        'INVALID_CREDENTIALS',
        'Wrong number or password.',
      );
    }
    _limit.reset(phone);
    return user;
  }

  /// Counts toward the same limit as login, by the user's number.
  void _verifyOwnPassword(Row user, String password, ApiError wrong) {
    final key = user['mobile_number'] as String;
    _throwIfLimited(key);
    if (!verifyPassword(password, user['password_hash'])) {
      _limit.fail(key);
      throw wrong;
    }
    _limit.reset(key);
  }

  void _throwIfLimited(String key) {
    if (_limit.retryAfter(key) case final seconds?) {
      throw ApiError(
        429,
        'TOO_MANY_ATTEMPTS',
        'Try again later.',
        retryAfter: seconds,
      );
    }
  }

  void _ensureFree(String phone) {
    if (_store.userByPhone(phone) != null) {
      throw const ApiError(
        409,
        'PHONE_TAKEN',
        'This number already has an account.',
      );
    }
  }

  Row? _companyOf(Row user) => switch (user['company_id']) {
    final int id => _store.company(id),
    _ => null,
  };

  /// A new refresh token for [sessionId], one per device, and the
  /// contract's `Session`.
  Json _startSession(Row user, String sessionId, String? deviceName) {
    final token = randomToken(32);
    final now = _now();
    _store.refreshTokens.add({
      'token_hash': tokenHash(token),
      'user_id': user['id'],
      'session_id': sessionId,
      'device_name': deviceName,
      'created_at': _iso(now),
      'expires_at': _iso(now.add(_refreshLifetime)),
      'revoked': false,
      'replaced_by': null,
    });
    return {
      'access_token': _jwt.sign(user['id'], sessionId),
      'token_type': 'Bearer',
      'expires_in': Jwt.lifetime.inSeconds,
      'refresh_token': token,
      'refresh_expires_in': _refreshLifetime.inSeconds,
      'user': _publicUser(user),
    };
  }

  void _revokeTokens(bool Function(Row token) where) {
    for (final token in _store.refreshTokens.where(where)) {
      token['revoked'] = true;
    }
  }

  static Json _publicUser(Row user) => {
    for (final key in [
      'id',
      'full_name',
      'mobile_number',
      'role',
      'company_id',
    ])
      key: user[key],
  };

  static String _iso(DateTime time) => time.toUtc().toIso8601String();

  static Future<Json> _readJson(HttpRequest request) async {
    try {
      if (jsonDecode(await utf8.decodeStream(request)) case final Json body) {
        return body;
      }
    } on FormatException {
      // Answered below like any other body that is not a JSON object.
    }
    throw const ApiError(
      422,
      'VALIDATION_FAILED',
      'The body must be a JSON object.',
    );
  }

  static void _write(HttpResponse response, int status, Object? body) {
    response.statusCode = status;
    if (body == null) return;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(body));
  }
}

/// Reads the body and collects every problem for a single 422. Prism checks
/// the full schema in front; these are the rules the server must own.
class _Fields {
  _Fields(this._body);

  static final _phoneRule = RegExp(r'^\+201[0125][0-9]{8}$');
  static final _letter = RegExp(r'[A-Za-zء-ي]');
  static final _digit = RegExp(r'[0-9٠-٩]');

  final Json _body;
  final _read = <String>{};
  final _errors = <String, List<String>>{};

  String text(String name, {int min = 1, required int max}) {
    final value = optional(name, max: max);
    if (value == null && !_errors.containsKey(name)) _fail(name, 'REQUIRED');
    if (value != null && value.length < min) _fail(name, 'INVALID_FORMAT');
    return value ?? '';
  }

  String? optional(String name, {required int max}) {
    _read.add(name);
    final value = _body[name];
    if (value == null) return null;
    if (value is String && value.length <= max) return value;
    _fail(name, 'INVALID_FORMAT');
    return null;
  }

  String phone(String name) {
    final value = text(name, max: 13);
    if (value.isNotEmpty && !_phoneRule.hasMatch(value)) {
      _fail(name, 'INVALID_FORMAT');
    }
    return value;
  }

  /// R15: at least 8 characters, a letter and a digit, Arabic included.
  String newPassword(String name) {
    final value = text(name, max: 128);
    final weak =
        value.length < 8 || !_letter.hasMatch(value) || !_digit.hasMatch(value);
    if (value.isNotEmpty && weak) _fail(name, 'PASSWORD_TOO_WEAK');
    return value;
  }

  Json company() {
    final contactMobile = optional('contact_mobile', max: 13);
    if (contactMobile != null && !_phoneRule.hasMatch(contactMobile)) {
      _fail('contact_mobile', 'INVALID_FORMAT');
    }
    return {
      'company_name': text('company_name', min: 2, max: 150),
      'contact_mobile': contactMobile,
      'contact_email': optional('contact_email', max: 254),
    };
  }

  /// R24: the user accepted the terms the server has now.
  void terms() {
    final version = text('accepted_terms_version', max: 20);
    if (version.isNotEmpty && version != termsVersion) {
      _fail('accepted_terms_version', 'UNKNOWN_TERMS_VERSION');
    }
  }

  /// Unknown fields are refused too, so nobody can send `role`.
  void done() {
    for (final name in _body.keys.where((name) => !_read.contains(name))) {
      _fail(name, 'UNKNOWN_FIELD');
    }
    if (_errors.isNotEmpty) {
      throw ApiError(
        422,
        'VALIDATION_FAILED',
        'Some fields are invalid.',
        extra: {'fields': _errors},
      );
    }
  }

  void _fail(String name, String code) => (_errors[name] ??= []).add(code);
}
