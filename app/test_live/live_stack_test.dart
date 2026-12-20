// Runs the app's real data layer against the running mock behind Prism:
//   flutter test test_live --dart-define=SEED_PW=<seedPassword in mock_server/lib/store.dart>
// Needs `dart run bin/server.dart` (mock_server) and Prism on port 4010.
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markob/core/network/api_client.dart';
import 'package:markob/core/session/session_events.dart';
import 'package:markob/features/auth/data/auth_api.dart';
import 'package:markob/features/auth/data/auth_repository_impl.dart';
import 'package:markob/features/auth/domain/auth_failure.dart';
import 'package:markob/features/auth/domain/phone_number.dart';
import 'package:markob/features/auth/domain/registration.dart';
import 'package:markob/features/locations/data/locations_repository_impl.dart';

import '../test/support/fakes.dart';

const _seed = String.fromEnvironment('SEED_PW');
const _baseUrl = 'http://127.0.0.1:4010';
const _name = 'أحمد دويدار';

void main() {
  var counter = DateTime.now().microsecondsSinceEpoch % 100000000;

  /// A number nobody registered yet, so tests do not depend on each other.
  PhoneNumber freshPhone() =>
      PhoneNumber.tryParse('010${(counter++).toString().padLeft(8, '0')}')!;

  AuthRepositoryImpl device([MemoryTokens? tokens]) {
    final store = tokens ?? MemoryTokens();
    return AuthRepositoryImpl(
      AuthApi(
        createApiClient(
          baseUrl: _baseUrl,
          tokens: store,
          events: SessionEvents(),
        ),
      ),
      store,
    );
  }

  Future<PhoneNumber> register(AuthRepositoryImpl repo) async {
    final phone = freshPhone();
    await repo.registerCustomer(
      CustomerRegistration(
        fullName: _name,
        phone: phone,
        password: 'Markob2026',
      ),
    );
    return phone;
  }

  test('the name you register with is the name you get back', () async {
    final tokens = MemoryTokens();
    final repo = device(tokens);
    final phone = freshPhone();

    final user = await repo.registerCustomer(
      CustomerRegistration(
        fullName: _name,
        phone: phone,
        password: 'Markob2026',
      ),
    );
    expect(user.fullName, _name);
    expect(user.phone, phone);
    expect((await repo.restoreSession())?.fullName, _name);

    await repo.logout();
    expect(tokens.tokens, isNull);
    expect((await device().login(phone, 'Markob2026')).fullName, _name);
    await expectLater(
      device().login(phone, 'Markob2027'),
      throwsA(const InvalidCredentials()),
    );
  });

  test('change password is checked, and only the new one works', () async {
    final repo = device();
    final phone = await register(repo);

    await expectLater(
      repo.changePassword(current: 'wrong-one-1', newPassword: 'Markob2027'),
      throwsA(const WrongPassword()),
    );
    await repo.changePassword(current: 'Markob2026', newPassword: 'Markob2027');

    await expectLater(
      device().login(phone, 'Markob2026'),
      throwsA(const InvalidCredentials()),
    );
    expect((await device().login(phone, 'Markob2027')).fullName, _name);
  });

  test('the same number cannot register twice', () async {
    final phone = await register(device());

    await expectLater(
      device().registerCustomer(
        CustomerRegistration(
          fullName: 'غيري',
          phone: phone,
          password: 'Markob2026',
        ),
      ),
      throwsA(const PhoneTaken()),
    );
  });

  test('another device cannot refresh after the password changes', () async {
    final first = device();
    final phone = await register(first);
    final otherTokens = MemoryTokens();
    await device(otherTokens).login(phone, 'Markob2026');

    await first.changePassword(
      current: 'Markob2026',
      newPassword: 'Markob2027',
    );

    final refresh = otherTokens.tokens!.refresh;
    await expectLater(
      Dio(
        BaseOptions(baseUrl: _baseUrl),
      ).post<void>('/auth/refresh', data: {'refresh_token': refresh}),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          401,
        ),
      ),
    );
  });

  test('a deleted account frees its number and cannot sign in', () async {
    final repo = device();
    final phone = await register(repo);

    await expectLater(
      repo.deleteAccount('wrong-one-1'),
      throwsA(const WrongPassword()),
    );
    await repo.deleteAccount('Markob2026');

    await expectLater(
      device().login(phone, 'Markob2026'),
      throwsA(const InvalidCredentials()),
    );
    final again = await device().registerCustomer(
      CustomerRegistration(
        fullName: 'جديد',
        phone: phone,
        password: 'Markob2026',
      ),
    );
    expect(again.fullName, 'جديد');
  });

  test('every seeded state reaches the app as its own failure', () async {
    final cases = {
      '+201000000003': const PendingApproval(),
      '+201000000005': const AccountSuspended(),
      '+201000000006': const RoleNotSupported(),
    };
    for (final MapEntry(key: number, value: failure) in cases.entries) {
      await expectLater(
        device().login(PhoneNumber.tryParse(number)!, _seed),
        throwsA(failure),
        reason: number,
      );
    }
    await expectLater(
      device().login(PhoneNumber.tryParse('+201000000004')!, _seed),
      throwsA(
        isA<ApplicationRejected>().having(
          (f) => f.reason,
          'reason',
          isNotEmpty,
        ),
      ),
    );
    final admin = await device().login(
      PhoneNumber.tryParse('+201000000002')!,
      _seed,
    );
    expect(admin.companyId, isNotNull);
  });

  test('governorates come in both languages with the same ids', () async {
    final tokens = MemoryTokens();
    await register(device(tokens));
    final locations = LocationsRepositoryImpl(
      createApiClient(
        baseUrl: _baseUrl,
        tokens: tokens,
        events: SessionEvents(),
      ),
    );

    final ar = await locations.getGovernorates('ar');
    final en = await locations.getGovernorates('en');

    final cairo = ar.firstWhere((g) => g.name == 'القاهرة');
    expect(en.firstWhere((g) => g.name == 'Cairo').id, cairo.id);
    expect(cairo.centers.map((c) => c.name), contains('حلوان'));
  });
}
