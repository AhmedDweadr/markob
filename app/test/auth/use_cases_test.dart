import 'package:flutter_test/flutter_test.dart';
import 'package:markob/features/auth/domain/auth_failure.dart';
import 'package:markob/features/auth/domain/auth_use_cases.dart';
import 'package:markob/features/auth/domain/phone_number.dart';
import 'package:markob/features/auth/domain/registration.dart';

import '../support/fakes.dart';

void main() {
  final repository = FakeAuthRepository();
  final phone = PhoneNumber.tryParse('01012345678')!;
  const company = CompanyDetails(name: 'الدلتا');

  test('each use case returns what the repository returns', () async {
    expect(await Login(repository)(phone, 'x'), customer);
    expect(
      await RegisterCustomer(repository)(
        CustomerRegistration(fullName: 'x', phone: phone, password: 'x'),
      ),
      customer,
    );
    repository.restored = customer;
    expect(await RestoreSession(repository)(), customer);
  });

  test('each use case passes the failure through', () async {
    repository.failure = const PhoneTaken();
    final calls = <Future<void> Function()>[
      () => Login(repository)(phone, 'x'),
      () => ApplyAsCompanyAdmin(repository)(
        CompanyApplication(
          fullName: 'x',
          phone: phone,
          password: 'x',
          company: company,
        ),
      ),
      () => ResubmitApplication(repository)(
        phone: phone,
        password: 'x',
        company: company,
      ),
      () => ChangePassword(repository)(current: 'x', newPassword: 'y'),
      () => DeleteAccount(repository)('x'),
    ];
    for (final call in calls) {
      await expectLater(call(), throwsA(const PhoneTaken()));
    }
  });
}
