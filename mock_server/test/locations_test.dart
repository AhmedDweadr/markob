import 'dart:convert';
import 'dart:io';

import 'package:markob_mock_server/auth_handlers.dart';
import 'package:markob_mock_server/store.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late File dataFile;
  late HttpServer server;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('markob_mock_');
    dataFile = File('${dir.path}/db.json');
    server = await serve(dataFile: dataFile, port: 0);
  });

  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  Future<(int, Object?)> send(
    String method,
    String path, {
    Object? body,
    String? token,
    String? language,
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
      if (language != null) {
        request.headers.set(HttpHeaders.acceptLanguageHeader, language);
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close();
      return (
        response.statusCode,
        jsonDecode(await utf8.decodeStream(response)),
      );
    } finally {
      client.close();
    }
  }

  Future<String> token() async {
    final (_, body) = await send(
      'POST',
      '/auth/login',
      body: {'mobile_number': '+201000000002', 'password': seedPassword},
    );
    return (body as Map)['access_token'] as String;
  }

  Map<String, dynamic> byName(Object? list, String name) => (list as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((g) => g['name'] == name);

  test('names follow Accept-Language, and ids stay the same', () async {
    final access = await token();
    final (arStatus, ar) = await send(
      'GET',
      '/governorates',
      token: access,
      language: 'ar',
    );
    final (_, en) = await send(
      'GET',
      '/governorates',
      token: access,
      language: 'en',
    );
    expect(arStatus, 200);
    final cairo = byName(ar, 'القاهرة');
    expect(byName(en, 'Cairo')['id'], cairo['id']);
    expect(
      (cairo['centers'] as List).map((c) => c['name']),
      containsAll(['حلوان', 'مدينة نصر']),
    );
  });

  test('no Accept-Language means Arabic', () async {
    final (_, body) = await send('GET', '/governorates', token: await token());
    expect(byName(body, 'الجيزة')['centers'], isNotEmpty);
  });

  test('governorates and centers are sorted by name', () async {
    final (_, body) = await send(
      'GET',
      '/governorates',
      token: await token(),
      language: 'en',
    );
    final names = [for (final g in body as List) g['name'] as String];
    expect(names, [...names]..sort());
    final giza = [for (final c in byName(body, 'Giza')['centers']) c['name']];
    expect(giza, [...giza]..sort());
  });

  test('needs a signed-in user', () async {
    final (status, body) = await send('GET', '/governorates');
    expect(status, 401);
    expect((body as Map)['code'], 'UNAUTHENTICATED');
  });

  test('an old db.json without locations gets them on start', () async {
    await server.close(force: true);
    final db = jsonDecode(dataFile.readAsStringSync()) as Map;
    db
      ..remove('governorates')
      ..remove('centers');
    dataFile.writeAsStringSync(jsonEncode(db));
    server = await serve(dataFile: dataFile, port: 0);

    final (status, body) = await send(
      'GET',
      '/governorates',
      token: await token(),
    );
    expect(status, 200);
    expect(body, isNotEmpty);
  });
}
