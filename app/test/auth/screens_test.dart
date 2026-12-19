import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markob/app.dart';
import 'package:markob/core/session/session_events.dart';
import 'package:markob/features/auth/domain/auth_failure.dart';
import 'package:markob/features/auth/domain/auth_repository.dart';
import 'package:markob/features/auth/domain/auth_use_cases.dart';
import 'package:markob/features/auth/presentation/cubits/auth_cubit.dart';

import '../support/fakes.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());

  Future<void> openApp(WidgetTester tester, {String language = 'ar'}) async {
    tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      RepositoryProvider<AuthRepository>.value(
        value: repository,
        child: BlocProvider(
          create: (_) => AuthCubit(
            restoreSession: RestoreSession(repository),
            logout: Logout(repository),
            sessionEnds: SessionEvents().stream,
          )..restore(),
          child: const MarkobApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signIn(
    WidgetTester tester, {
    String phone = '01012345678',
  }) async {
    await tester.enterText(find.byType(TextFormField).at(0), phone);
    await tester.enterText(find.byType(TextFormField).at(1), 'Markob2026');
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الدخول'));
    await tester.pumpAndSettle();
  }

  testWidgets('signs in and opens the account', (tester) async {
    await openApp(tester);
    await signIn(tester);

    expect(find.text('حسابي'), findsOneWidget);
    expect(find.text('منى حسن'), findsOneWidget);
  });

  testWidgets('checks the number before sending anything', (tester) async {
    await openApp(tester);
    repository.failure = const ServerFailure();
    await signIn(tester, phone: '0123');

    expect(find.text('اكتب رقم موبايل مصري صحيح'), findsOneWidget);
    expect(find.text('حصلت مشكلة عندنا. حاول تاني.'), findsNothing);
  });

  testWidgets('shows a pending application', (tester) async {
    await openApp(tester);
    repository.failure = const PendingApproval();
    await signIn(tester);

    expect(find.text('طلبك تحت المراجعة'), findsOneWidget);
  });

  testWidgets('shows the rejection reason', (tester) async {
    await openApp(tester);
    repository.failure = const ApplicationRejected('البيانات ناقصة');
    await signIn(tester);

    expect(find.text('طلبك اترفض'), findsOneWidget);
    expect(find.text('السبب: البيانات ناقصة'), findsOneWidget);
  });

  testWidgets('shows a wrong password under the form', (tester) async {
    await openApp(tester);
    repository.failure = const InvalidCredentials();
    await signIn(tester);

    expect(find.text('الرقم أو كلمة المرور غلط'), findsOneWidget);
  });

  testWidgets('signing out returns to sign in', (tester) async {
    repository.restored = customer;
    await openApp(tester);
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'تسجيل الدخول'), findsOneWidget);
  });

  testWidgets('register asks for the terms and the company fields', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.text('اسم الشركة'), findsNothing);

    await tester.tap(find.text('مدير شركة'));
    await tester.pumpAndSettle();
    expect(find.text('اسم الشركة'), findsOneWidget);

    final send = find.widgetWithText(FilledButton, 'ابعت الطلب');
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('لازم توافق على الشروط علشان تكمل'), findsOneWidget);
  });

  testWidgets('right to left in Arabic, left to right in English', (
    tester,
  ) async {
    await openApp(tester);
    expect(
      Directionality.of(tester.element(find.byType(TextFormField).first)),
      TextDirection.rtl,
    );

    await openApp(tester, language: 'en');
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Sign in').first)),
      TextDirection.ltr,
    );
  });

  testWidgets('works in the dark theme', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await openApp(tester);

    final context = tester.element(find.byType(TextFormField).first);
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.widgetWithText(FilledButton, label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('a new customer is signed in at once', (tester) async {
    await openApp(tester);
    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'منى حسن');
    await tester.enterText(fields.at(1), '01012345678');
    await tester.enterText(fields.at(2), 'Markob2026');
    await tester.tap(find.byType(Checkbox));
    await tapButton(tester, 'إنشاء حساب');

    expect(find.text('حسابي'), findsOneWidget);
  });

  testWidgets('a rejected admin can resend the application', (tester) async {
    await openApp(tester);
    repository.failure = const ApplicationRejected(null);
    await signIn(tester);
    repository.failure = null;
    await tester.enterText(find.byType(TextFormField).first, 'الدلتا ترانس');
    await tapButton(tester, 'عدّل وابعت تاني');

    expect(find.text('طلبك تحت المراجعة'), findsOneWidget);
  });

  testWidgets('changes the password', (tester) async {
    repository.restored = customer;
    await openApp(tester);
    await tester.tap(find.text('تغيير كلمة المرور'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Markob2026');
    await tester.enterText(fields.at(1), 'weak');
    await tapButton(tester, 'حفظ');
    expect(find.text('8 حروف على الأقل، وفيها حرف ورقم'), findsOneWidget);

    await tester.enterText(fields.at(1), 'Markob2027');
    await tapButton(tester, 'حفظ');
    expect(find.text('كلمة المرور اتغيرت'), findsOneWidget);
    expect(find.text('حسابي'), findsOneWidget);
  });

  testWidgets('deleting the account returns to sign in', (tester) async {
    repository.restored = customer;
    await openApp(tester);
    await tester.tap(find.text('حذف الحساب'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Markob2026');
    await tapButton(tester, 'احذف حسابي');

    expect(find.widgetWithText(FilledButton, 'تسجيل الدخول'), findsOneWidget);
  });
}
