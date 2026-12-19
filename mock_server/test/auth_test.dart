import 'dart:convert';
import 'dart:io';

import 'package:markob_mock_server/auth_handlers.dart';
import 'package:markob_mock_server/store.dart';
import 'package:test/test.dart';

const _phone = '+201012345678';
const _password = 'Secret2026';

void main() {
  late Directory dir;
  late File dataFile;
  late HttpServer server;
  late DateTime now;

  Future<void> start() async {
    server = await serve(dataFile: dataFile, port: 0, clock: () => now);
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('markob_mock_');
    dataFile = File('${dir.path}/db.json');
    now = DateTime.utc(2026, 12, 19, 10);
    await start();
  });

  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  Future<Response> send(
    String method,
    String path, {
    Object? body,
    String? token,
    String? raw,
  }) async {
    final client = HttpClient();
    try {
      final request = await client.openUrl(
        method,
        Uri.parse('http://127.0.0.1:${server.port}$path'),
      );
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null || raw != null) {
        request.headers.contentType = ContentType.json;
        request.write(raw ?? jsonEncode(body));
      }
      final response = await request.close();
      final text = await utf8.decodeStream(response);
      return Response(
        response.statusCode,
        text.isEmpty ? null : jsonDecode(text),
        response.headers,
      );
    } finally {
      client.close();
    }
  }

  Future<Response> register({String name = 'منى حسن'}) => send(
    'POST',
    '/auth/register/customer',
    body: {
      'full_name': name,
      'mobile_number': _phone,
      'password': _password,
      'accepted_terms_version': termsVersion,
    },
  );

  Future<Response> login(String phone, String password) => send(
    'POST',
    '/auth/login',
    body: {'mobile_number': phone, 'password': password},
  );

  Future<Response> refresh(String token) =>
      send('POST', '/auth/refresh', body: {'refresh_token': token});

  test('register, then me returns the same name and number', () async {
    final registered = await register(name: 'سارة علي');
    expect(registered.status, 201);

    final me = await send(
      'GET',
      '/auth/me',
      token: registered.body['access_token'],
    );
    expect(me.status, 200);
    expect(me.body['full_name'], 'سارة علي');
    expect(me.body['mobile_number'], _phone);
    expect(me.body['role'], 'CUSTOMER');
  });

  test(
    'register refuses a taken number, weak password and old terms',
    () async {
      await register();
      expect((await register()).body['code'], 'PHONE_TAKEN');

      final invalid = await send(
        'POST',
        '/auth/register/customer',
        body: {
          'full_name': 'منى حسن',
          'mobile_number': '+201099999999',
          'password': 'abcdefgh',
          'accepted_terms_version': '2020-01-01',
          'role': 'PLATFORM_ADMIN',
        },
      );
      expect(invalid.status, 422);
      expect(invalid.body['fields'], {
        'password': ['PASSWORD_TOO_WEAK'],
        'accepted_terms_version': ['UNKNOWN_TERMS_VERSION'],
        'role': ['UNKNOWN_FIELD'],
      });
    },
  );

  test('login works with the registered password, not a wrong one', () async {
    await register();
    final ok = await login(_phone, _password);
    expect(ok.status, 200);
    expect(ok.body['user']['mobile_number'], _phone);

    final wrong = await login(_phone, 'Wrong2026');
    expect(wrong.status, 401);
    expect(wrong.body['code'], 'INVALID_CREDENTIALS');
    expect((await login('+201099999999', _password)).status, 401);
  });

  test('changed password is remembered after a restart', () async {
    final session = (await register()).body;
    final other = (await login(_phone, _password)).body;

    final changed = await send(
      'PUT',
      '/auth/password',
      token: session['access_token'],
      body: {'current_password': _password, 'new_password': 'Newpass2026'},
    );
    expect(changed.status, 204);
    expect((await refresh(other['refresh_token'])).status, 401);
    expect((await refresh(session['refresh_token'])).status, 200);

    await server.close(force: true);
    await start();
    expect((await login(_phone, _password)).status, 401);
    expect((await login(_phone, 'Newpass2026')).status, 200);
  });

  test('change password refuses a wrong current password', () async {
    final session = (await register()).body;
    final wrong = await send(
      'PUT',
      '/auth/password',
      token: session['access_token'],
      body: {'current_password': 'Wrong2026', 'new_password': 'Newpass2026'},
    );
    expect(wrong.status, 422);
    expect(wrong.body['code'], 'WRONG_CURRENT_PASSWORD');
  });

  test('refresh rotates, and late reuse ends the session', () async {
    final first = (await register()).body['refresh_token'] as String;
    final second = await refresh(first);
    expect(second.status, 200);
    expect(second.body['refresh_token'], isNot(first));

    // Within the grace window the lost reply is sent again.
    final again = await refresh(first);
    expect(again.body['refresh_token'], second.body['refresh_token']);

    now = now.add(const Duration(seconds: 31));
    final reused = await refresh(first);
    expect(reused.status, 401);
    expect(reused.body['code'], 'INVALID_REFRESH_TOKEN');
    expect((await refresh(second.body['refresh_token'])).status, 401);
  });

  test('access token expires after 15 minutes', () async {
    final token = (await register()).body['access_token'];
    now = now.add(const Duration(minutes: 15));
    final me = await send('GET', '/auth/me', token: token);
    expect(me.status, 401);
    expect(me.body['code'], 'UNAUTHENTICATED');
  });

  test('a token signed with another algorithm is refused', () async {
    final token = (await register()).body['access_token'] as String;
    final parts = token.split('.');
    final none = base64Url
        .encode(utf8.encode('{"alg":"none"}'))
        .replaceAll('=', '');
    final me = await send('GET', '/auth/me', token: '$none.${parts[1]}.');
    expect(me.status, 401);
  });

  test('logout makes the refresh token unusable', () async {
    final token = (await register()).body['refresh_token'];
    final out = await send(
      'POST',
      '/auth/logout',
      body: {'refresh_token': token},
    );
    expect(out.status, 204);
    expect((await refresh(token)).status, 401);
  });

  test('each seeded account gets its own answer', () async {
    Future<Response> seeded(int n) => login('+20100000000$n', seedPassword);

    expect((await seeded(1)).body['user']['role'], 'PLATFORM_ADMIN');
    expect((await seeded(2)).body['user']['company_id'], isNotNull);
    expect((await seeded(3)).body['code'], 'APPLICATION_PENDING');
    final rejected = await seeded(4);
    expect(rejected.status, 403);
    expect(rejected.body['code'], 'APPLICATION_REJECTED');
    expect(rejected.body['rejection_reason'], isNotEmpty);
    expect((await seeded(5)).body['code'], 'ACCOUNT_SUSPENDED');
    expect((await seeded(6)).body['code'], 'ROLE_NOT_SUPPORTED');
  });

  test('a rejected admin can resubmit once, then waits', () async {
    final body = {
      'mobile_number': '+201000000004',
      'password': seedPassword,
      'company_name': 'الصعيد إكسبريس',
    };
    final wrong = await send(
      'POST',
      '/auth/register/company/resubmit',
      body: {...body, 'password': 'Wrong2026'},
    );
    expect(wrong.status, 401);

    final resent = await send(
      'POST',
      '/auth/register/company/resubmit',
      body: body,
    );
    expect(resent.status, 202);
    expect(
      (await login('+201000000004', seedPassword)).body['code'],
      'APPLICATION_PENDING',
    );
    final again = await send(
      'POST',
      '/auth/register/company/resubmit',
      body: body,
    );
    expect(again.body['code'], 'APPLICATION_NOT_REJECTED');
  });

  test('a company application waits for review', () async {
    final applied = await send(
      'POST',
      '/auth/register/company',
      body: {
        'full_name': 'هشام الدلتا',
        'mobile_number': _phone,
        'password': _password,
        'company_name': 'الدلتا ترانس',
        'accepted_terms_version': termsVersion,
      },
    );
    expect(applied.status, 202);
    expect(applied.body, {'application_status': 'PENDING'});
    expect(
      (await login(_phone, _password)).body['code'],
      'APPLICATION_PENDING',
    );
  });

  test('a deleted account frees its number', () async {
    final token = (await register()).body['access_token'];
    final wrong = await send(
      'DELETE',
      '/auth/account',
      token: token,
      body: {'password': 'Wrong2026'},
    );
    expect(wrong.body['code'], 'WRONG_PASSWORD');

    final deleted = await send(
      'DELETE',
      '/auth/account',
      token: token,
      body: {'password': _password},
    );
    expect(deleted.status, 204);
    expect((await send('GET', '/auth/me', token: token)).status, 401);
    expect((await register()).status, 201);
  });

  test('too many wrong passwords give 429 until the window passes', () async {
    await register();
    for (var i = 0; i < 5; i++) {
      expect((await login(_phone, 'Wrong2026')).status, 401);
    }
    final limited = await login(_phone, _password);
    expect(limited.status, 429);
    expect(limited.body['code'], 'TOO_MANY_ATTEMPTS');
    expect(int.parse(limited.headers.value('retry-after')!), 900);

    now = now.add(const Duration(minutes: 15));
    expect((await login(_phone, _password)).status, 200);
  });

  test('passwords are not stored in plain text', () async {
    await register();
    final data = await dataFile.readAsString();
    expect(data, isNot(contains(_password)));
    expect(data, isNot(contains(seedPassword)));
  });

  test('unknown paths and malformed JSON use the Error shape', () async {
    final missing = await send('GET', '/nothing');
    expect(missing.status, 404);
    expect(missing.body['code'], 'NOT_FOUND');

    final malformed = await send('POST', '/auth/login', raw: '{not json');
    expect(malformed.status, 422);
    expect(malformed.body['code'], 'VALIDATION_FAILED');
  });
}

class Response {
  Response(this.status, this.body, this.headers);

  final int status;
  final dynamic body;
  final HttpHeaders headers;
}
