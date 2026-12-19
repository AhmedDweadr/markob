import 'package:flutter_test/flutter_test.dart';
import 'package:markob/core/network/api_client.dart';
import 'package:markob/core/session/session_events.dart';
import 'package:markob/core/session/tokens.dart';
import 'package:markob/features/auth/data/auth_api.dart';
import 'package:markob/features/auth/data/auth_repository_impl.dart';
import 'package:markob/features/auth/domain/auth_failure.dart';
import 'package:markob/features/auth/domain/auth_user.dart';
import 'package:markob/features/auth/domain/phone_number.dart';
import 'package:markob/features/auth/domain/registration.dart';

import '../support/fakes.dart';

void main() {
  late FakeServer server;
  late MemoryTokens tokens;
  late AuthRepositoryImpl repository;
  final phone = PhoneNumber.tryParse('01012345678')!;
  const saved = Tokens(access: 'old-access', refresh: 'old-refresh');

  setUp(() {
    server = FakeServer((_) async => const Reply(204));
    tokens = MemoryTokens();
    final dio = createApiClient(
      baseUrl: 'http://test',
      tokens: tokens,
      events: SessionEvents(),
      adapter: server,
    );
    repository = AuthRepositoryImpl(AuthApi(dio), tokens);
  });

  void replyWith(int status, [Json? body]) =>
      server.handler = (_) async => Reply(status, body);

  group('login', () {
    test('saves the tokens and returns the user from the contract', () async {
      replyWith(200, Contract.example('/auth/login', 'post', 200, 'customer'));

      final user = await repository.login(phone, 'Markob2026');

      expect(user, customer);
      expect(tokens.tokens?.refresh, 'mock-refresh-token-opaque-value');
      final sent = server.requests.single;
      expect(sent.data, {
        'mobile_number': '+201012345678',
        'password': 'Markob2026',
      });
      expect(sent.headers['Authorization'], isNull);
    });

    test('reads the company id of a company admin', () async {
      replyWith(
        200,
        Contract.example('/auth/login', 'post', 200, 'company_admin'),
      );

      final user = await repository.login(phone, 'x');

      expect(user.role, UserRole.companyAdmin);
      expect(user.companyId, 10);
    });

    test('maps every 403 example of the contract to its failure', () async {
      const expected = {
        'application_pending': PendingApproval(),
        'application_rejected': ApplicationRejected(
          'لم نتمكن من التواصل مع رقم الشركة.',
        ),
        'account_suspended': AccountSuspended(),
        'role_not_supported': RoleNotSupported(),
      };
      expect(
        Contract.exampleNames('/auth/login', 'post', 403),
        unorderedEquals(expected.keys),
      );
      for (final MapEntry(:key, :value) in expected.entries) {
        replyWith(403, Contract.example('/auth/login', 'post', 403, key));
        await expectLater(repository.login(phone, 'x'), throwsA(value));
        expect(tokens.tokens, isNull, reason: 'no tokens for $key');
      }
    });

    test('maps the other errors', () async {
      final cases = {
        401: ('invalid_credentials', const InvalidCredentials()),
        422: ('validation_failed', const InvalidInput()),
        429: ('too_many_attempts', const TooManyAttempts()),
      };
      for (final MapEntry(key: status, value: (name, failure))
          in cases.entries) {
        replyWith(
          status,
          Contract.example('/auth/login', 'post', status, name),
        );
        await expectLater(repository.login(phone, 'x'), throwsA(failure));
      }
    });

    test('refuses a role the app does not know', () async {
      final body = Contract.example('/auth/login', 'post', 200, 'customer');
      replyWith(200, {
        ...body,
        'user': {...body['user'] as Json, 'role': 'DRIVER'},
      });

      await expectLater(
        repository.login(phone, 'x'),
        throwsA(const RoleNotSupported()),
      );
    });

    test('reports no connection', () async {
      server.offline = true;

      await expectLater(
        repository.login(phone, 'x'),
        throwsA(const NetworkFailure()),
      );
    });

    test('reports a reply that does not match the contract', () async {
      replyWith(200, {'unexpected': true});

      await expectLater(
        repository.login(phone, 'x'),
        throwsA(const ServerFailure()),
      );
    });
  });

  group('registration', () {
    test('a customer is signed in, and the terms version is sent', () async {
      replyWith(
        201,
        Contract.example('/auth/register/customer', 'post', 201, 'created'),
      );

      final user = await repository.registerCustomer(
        CustomerRegistration(
          fullName: 'منى حسن',
          phone: phone,
          password: 'Markob2026',
        ),
      );

      expect(user, customer);
      expect(tokens.tokens, isNotNull);
      expect(server.requests.single.data['accepted_terms_version'], isNotEmpty);
    });

    test(
      'a company application sends the company and gets no tokens',
      () async {
        replyWith(
          202,
          Contract.example('/auth/register/company', 'post', 202, 'pending'),
        );

        await repository.applyAsCompanyAdmin(
          CompanyApplication(
            fullName: 'هشام الدلتا',
            phone: phone,
            password: 'Delta2026',
            company: const CompanyDetails(name: 'الدلتا ترانس'),
          ),
        );

        final sent = server.requests.single.data as Json;
        expect(sent['company_name'], 'الدلتا ترانس');
        expect(sent.containsKey('role'), isFalse);
        expect(tokens.tokens, isNull);
      },
    );

    test('a number that already has an account', () async {
      replyWith(
        409,
        Contract.example('/auth/register/customer', 'post', 409, 'phone_taken'),
      );

      await expectLater(
        repository.registerCustomer(
          CustomerRegistration(fullName: 'x', phone: phone, password: 'x'),
        ),
        throwsA(const PhoneTaken()),
      );
    });
  });

  group('session', () {
    test('there is nothing to restore without saved tokens', () async {
      expect(await repository.restoreSession(), isNull);
      expect(server.requests, isEmpty);
    });

    test('restores the user with saved tokens', () async {
      tokens.tokens = saved;
      replyWith(200, Contract.example('/auth/me', 'get', 200, 'customer'));

      expect(await repository.restoreSession(), customer);
      expect(
        server.requests.single.headers['Authorization'],
        'Bearer old-access',
      );
    });

    test('restores after the access token expired', () async {
      tokens.tokens = saved;
      final refreshed = Contract.example(
        '/auth/refresh',
        'post',
        200,
        'refreshed',
      );
      server.handler = (r) async {
        if (r.path == '/auth/refresh') return Reply(200, refreshed);
        return r.headers['Authorization'] == 'Bearer old-access'
            ? const Reply(401, {'code': 'UNAUTHENTICATED'})
            : Reply(200, Contract.example('/auth/me', 'get', 200, 'customer'));
      };

      expect(await repository.restoreSession(), customer);
      expect(tokens.tokens?.access, refreshed['access_token']);
    });

    test('a suspended account is not restored', () async {
      tokens.tokens = saved;
      replyWith(
        403,
        Contract.example('/auth/me', 'get', 403, 'account_suspended'),
      );

      expect(await repository.restoreSession(), isNull);
      expect(tokens.tokens, isNull);
    });

    test(
      'sign out sends the refresh token and never refreshes first',
      () async {
        tokens.tokens = saved;

        await repository.logout();

        final sent = server.requests.single;
        expect(sent.path, '/auth/logout');
        expect(sent.data, {'refresh_token': 'old-refresh'});
        expect(sent.headers['Authorization'], isNull);
        expect(tokens.tokens, isNull);
      },
    );

    test('sign out clears the tokens even when the server fails', () async {
      tokens.tokens = saved;
      server.offline = true;

      await repository.logout();

      expect(tokens.tokens, isNull);
    });

    test('deleting the account clears the tokens', () async {
      tokens.tokens = saved;

      await repository.deleteAccount('Markob2026');

      expect(tokens.tokens, isNull);
      expect(server.requests.single.method, 'DELETE');
    });

    test('a wrong password keeps the account and the tokens', () async {
      tokens.tokens = saved;
      replyWith(
        422,
        Contract.example('/auth/account', 'delete', 422, 'wrong_password'),
      );

      await expectLater(
        repository.deleteAccount('x'),
        throwsA(const WrongPassword()),
      );
      expect(tokens.tokens, saved);
    });
  });
}
