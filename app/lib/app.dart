import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/cubits/auth_cubit.dart';
import 'features/auth/presentation/screens/account_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'l10n/app_localizations.dart';

class MarkobApp extends StatefulWidget {
  const MarkobApp({super.key});

  @override
  State<MarkobApp> createState() => _MarkobAppState();
}

class _MarkobAppState extends State<MarkobApp> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigator,
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (context) => AppLocalizations.of(context).appName,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    localeResolutionCallback: (device, supported) =>
        device?.languageCode == 'en' ? const Locale('en') : const Locale('ar'),
    home: BlocConsumer<AuthCubit, AuthState>(
      // Signing in or out replaces everything that was opened on top.
      listenWhen: (before, after) =>
          (before is Authenticated) != (after is Authenticated),
      listener: (_, _) =>
          _navigator.currentState?.popUntil((route) => route.isFirst),
      builder: (context, state) => switch (state) {
        AuthChecking() => const SplashScreen(),
        AuthRestoreFailed() => const SplashScreen(failed: true),
        Unauthenticated(:final notice) => LoginScreen(notice: notice),
        Authenticated(:final user) => AccountScreen(user: user),
      },
    ),
  );
}
