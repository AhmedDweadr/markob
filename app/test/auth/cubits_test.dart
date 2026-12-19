import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markob/core/session/session_events.dart';
import 'package:markob/features/auth/domain/auth_failure.dart';
import 'package:markob/features/auth/domain/auth_use_cases.dart';
import 'package:markob/features/auth/domain/auth_user.dart';
import 'package:markob/features/auth/domain/phone_number.dart';
import 'package:markob/features/auth/domain/registration.dart';
import 'package:markob/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:markob/features/auth/presentation/cubits/form_cubits.dart';

import '../support/fakes.dart';

void main() {
  late FakeAuthRepository repository;
  late StreamController<SessionEnd> sessionEnds;
  final phone = PhoneNumber.tryParse('01012345678')!;

  setUp(() {
    repository = FakeAuthRepository();
    sessionEnds = StreamController<SessionEnd>.broadcast();
  });

  tearDown(() => sessionEnds.close());

  AuthCubit authCubit() => AuthCubit(
    restoreSession: RestoreSession(repository),
    logout: Logout(repository),
    sessionEnds: sessionEnds.stream,
  );

  group('AuthCubit', () {
    blocTest<AuthCubit, AuthState>(
      'is signed out when nothing is saved',
      build: authCubit,
      act: (cubit) => cubit.restore(),
      expect: () => [const AuthChecking(), const Unauthenticated()],
    );

    blocTest<AuthCubit, AuthState>(
      'restores the saved user',
      setUp: () => repository.restored = customer,
      build: authCubit,
      act: (cubit) => cubit.restore(),
      expect: () => [const AuthChecking(), Authenticated(customer)],
    );

    blocTest<AuthCubit, AuthState>(
      'offers a retry without signing out when offline',
      setUp: () => repository.failure = const NetworkFailure(),
      build: authCubit,
      act: (cubit) => cubit.restore(),
      expect: () => [const AuthChecking(), const AuthRestoreFailed()],
    );

    blocTest<AuthCubit, AuthState>(
      'signs out with a notice when the account is suspended',
      build: authCubit,
      seed: () => Authenticated(customer),
      act: (_) => sessionEnds.add(SessionEnd.suspended),
      expect: () => [const Unauthenticated(notice: AccountSuspended())],
    );

    blocTest<AuthCubit, AuthState>(
      'keeps the suspension notice when it arrives during restore',
      build: authCubit,
      act: (cubit) async {
        final gate = Completer<void>();
        repository.restoreGate = gate.future;
        final restoring = cubit.restore();
        sessionEnds.add(SessionEnd.suspended);
        await Future<void>.delayed(Duration.zero);
        gate.complete();
        await restoring;
      },
      expect: () => [
        const AuthChecking(),
        const Unauthenticated(notice: AccountSuspended()),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      'a second tap on sign out is ignored',
      build: authCubit,
      seed: () => Authenticated(customer),
      act: (cubit) => Future.wait([cubit.logout(), cubit.logout()]),
      expect: () => [const Unauthenticated()],
      verify: (_) => expect(repository.logouts, 1),
    );

    blocTest<AuthCubit, AuthState>(
      'signs out when asked',
      build: authCubit,
      seed: () => Authenticated(customer),
      act: (cubit) => cubit.logout(),
      expect: () => [const Unauthenticated()],
      verify: (_) => expect(repository.logouts, 1),
    );
  });

  group('LoginCubit', () {
    blocTest<LoginCubit, SubmitState<AuthUser>>(
      'returns the user',
      build: () => LoginCubit(Login(repository)),
      act: (cubit) => cubit.submit(phone, 'Markob2026'),
      expect: () => [
        const Submitting<AuthUser>(),
        SubmitDone<AuthUser>(customer),
      ],
    );

    blocTest<LoginCubit, SubmitState<AuthUser>>(
      'reports a pending application',
      setUp: () => repository.failure = const PendingApproval(),
      build: () => LoginCubit(Login(repository)),
      act: (cubit) => cubit.submit(phone, 'x'),
      expect: () => [
        const Submitting<AuthUser>(),
        const SubmitFailed<AuthUser>(PendingApproval()),
      ],
    );

    blocTest<LoginCubit, SubmitState<AuthUser>>(
      'ignores a second tap while the first is running',
      build: () => LoginCubit(Login(repository)),
      act: (cubit) =>
          Future.wait([cubit.submit(phone, 'x'), cubit.submit(phone, 'x')]),
      expect: () => [
        const Submitting<AuthUser>(),
        SubmitDone<AuthUser>(customer),
      ],
    );
  });

  blocTest<RegisterCubit, SubmitState<AuthUser?>>(
    'a company application ends with no user',
    build: () => RegisterCubit(
      RegisterCustomer(repository),
      ApplyAsCompanyAdmin(repository),
    ),
    act: (cubit) => cubit.apply(
      CompanyApplication(
        fullName: 'هشام',
        phone: phone,
        password: 'Delta2026',
        company: const CompanyDetails(name: 'الدلتا'),
      ),
    ),
    expect: () => [
      const Submitting<AuthUser?>(),
      const SubmitDone<AuthUser?>(null),
    ],
  );
}
