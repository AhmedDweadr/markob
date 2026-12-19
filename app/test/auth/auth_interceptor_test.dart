import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markob/core/network/api_client.dart';
import 'package:markob/core/network/auth_interceptor.dart';
import 'package:markob/core/session/session_events.dart';
import 'package:markob/core/session/tokens.dart';

import '../support/fakes.dart';

void main() {
  late FakeServer server;
  late MemoryTokens tokens;
  late SessionEvents events;
  late Dio dio;
  final refreshed = Contract.example('/auth/refresh', 'post', 200, 'refreshed');
  const expired = Tokens(access: 'expired', refresh: 'old-refresh');

  setUp(() {
    server = FakeServer((_) async => const Reply(200, {}));
    tokens = MemoryTokens(expired);
    events = SessionEvents();
    dio = createApiClient(
      baseUrl: 'http://test',
      tokens: tokens,
      events: events,
      adapter: server,
    );
  });

  /// Accepts only the refreshed access token, like a real server would.
  Future<Reply> serverWithRefresh(RequestOptions r) async {
    if (r.path == '/auth/refresh') return Reply(200, refreshed);
    final valid =
        r.headers['Authorization'] == 'Bearer ${refreshed['access_token']}';
    return valid
        ? const Reply(200, {})
        : const Reply(401, {'code': 'UNAUTHENTICATED'});
  }

  test('adds the token, except to public requests', () async {
    await dio.get<void>('/private');
    await dio.post<void>('/auth/login', options: Options(extra: publicRequest));

    expect(server.requests[0].headers['Authorization'], 'Bearer expired');
    expect(server.requests[1].headers['Authorization'], isNull);
  });

  test('requests that fail together share one refresh', () async {
    server.handler = serverWithRefresh;

    final replies = await Future.wait([
      dio.get<void>('/a'),
      dio.get<void>('/b'),
      dio.get<void>('/c'),
    ]);

    expect(replies.map((r) => r.statusCode), [200, 200, 200]);
    expect(
      server.requests.where((r) => r.path == '/auth/refresh'),
      hasLength(1),
    );
    expect(tokens.tokens?.access, refreshed['access_token']);
    expect(tokens.tokens?.refresh, refreshed['refresh_token']);
  });

  test('ends the session when the refresh token is refused', () async {
    server.handler = (r) async => r.path == '/auth/refresh'
        ? const Reply(401, {'code': 'INVALID_REFRESH_TOKEN'})
        : const Reply(401, {'code': 'UNAUTHENTICATED'});
    final ended = events.stream.first;

    await expectLater(dio.get<void>('/a'), throwsA(isA<DioException>()));

    expect(await ended, SessionEnd.expired);
    expect(tokens.tokens, isNull);
  });

  test('ends the session at once when the account is suspended', () async {
    server.handler = (_) async =>
        const Reply(403, {'code': 'ACCOUNT_SUSPENDED', 'message': ''});
    final ended = events.stream.first;

    await expectLater(dio.get<void>('/a'), throwsA(isA<DioException>()));

    expect(await ended, SessionEnd.suspended);
    expect(tokens.tokens, isNull);
  });

  test('a wrong password on login does not start a refresh', () async {
    tokens.tokens = null;
    server.handler = (_) async =>
        const Reply(401, {'code': 'INVALID_CREDENTIALS', 'message': ''});

    await expectLater(
      dio.post<void>('/auth/login', options: Options(extra: publicRequest)),
      throwsA(isA<DioException>()),
    );

    expect(server.requests, hasLength(1));
  });

  test('keeps the session when the refresh cannot reach the server', () async {
    // The first request gets 401, then the connection drops.
    server.handler = (_) async {
      server.offline = true;
      return const Reply(401, {'code': 'UNAUTHENTICATED'});
    };

    await expectLater(dio.get<void>('/a'), throwsA(isA<DioException>()));

    expect(tokens.tokens, expired);
  });

  test('never sends the token to another host', () async {
    await dio.get<void>('https://other.example/image.png');

    expect(server.requests.single.headers['Authorization'], isNull);
  });

  test('a broken refresh reply fails the request instead of hanging', () async {
    server.handler = (r) async => r.path == '/auth/refresh'
        ? const Reply(200, {})
        : const Reply(401, {'code': 'UNAUTHENTICATED'});

    await expectLater(
      dio.get<void>('/a').timeout(const Duration(seconds: 5)),
      throwsA(isA<DioException>()),
    );
    expect(tokens.tokens, expired);
  });

  test(
    'a refresh that finishes after sign out does not bring tokens back',
    () async {
      final release = Completer<void>();
      server.handler = (r) async {
        if (r.path != '/auth/refresh') {
          return const Reply(401, {'code': 'UNAUTHENTICATED'});
        }
        await release.future;
        return Reply(200, refreshed);
      };

      final request = dio.get<void>('/a');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tokens.clear();
      release.complete();

      await expectLater(request, throwsA(isA<DioException>()));
      expect(tokens.tokens, isNull);
    },
  );

  test(
    'a request from an ended session is not retried as the new user',
    () async {
      final reply = Completer<Reply>();
      server.handler = (_) => reply.future;

      final request = dio.get<void>('/a');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      tokens.tokens = const Tokens(access: 'user-b', refresh: 'b');
      reply.complete(const Reply(401, {'code': 'UNAUTHENTICATED'}));

      await expectLater(request, throwsA(isA<DioException>()));
      expect(server.requests, hasLength(1));
    },
  );

  test('a suspension found on the retry still ends the session', () async {
    server.handler = (r) async {
      if (r.path == '/auth/refresh') return Reply(200, refreshed);
      final fresh =
          r.headers['Authorization'] == 'Bearer ${refreshed['access_token']}';
      return fresh
          ? const Reply(403, {'code': 'ACCOUNT_SUSPENDED', 'message': ''})
          : const Reply(401, {'code': 'UNAUTHENTICATED'});
    };
    final ended = events.stream.first;

    await expectLater(dio.get<void>('/a'), throwsA(isA<DioException>()));

    expect(await ended, SessionEnd.suspended);
    expect(tokens.tokens, isNull);
  });

  test('a storage failure fails the request instead of hanging', () async {
    final broken = _BrokenTokens();
    final client = createApiClient(
      baseUrl: 'http://test',
      tokens: broken,
      events: events,
      adapter: server,
    );

    await expectLater(
      client.get<void>('/a').timeout(const Duration(seconds: 5)),
      throwsA(isA<DioException>()),
    );
  });
}

class _BrokenTokens extends MemoryTokens {
  @override
  Future<Tokens?> read() => throw StateError('keystore unavailable');
}
