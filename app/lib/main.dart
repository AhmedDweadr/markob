import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/network/api_client.dart';
import 'core/session/session_events.dart';
import 'core/session/tokens.dart';
import 'features/auth/data/auth_api.dart';
import 'features/auth/data/auth_repository_impl.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/auth/domain/auth_use_cases.dart';
import 'features/auth/presentation/cubits/auth_cubit.dart';

void main() {
  if (kReleaseMode && !AppConfig.apiBaseUrl.startsWith('https://')) {
    throw StateError('Release builds need an https API_BASE_URL.');
  }
  final tokens = SecureTokenStore();
  final events = SessionEvents();
  final dio = createApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    tokens: tokens,
    events: events,
  );
  final AuthRepository repository = AuthRepositoryImpl(AuthApi(dio), tokens);

  runApp(
    RepositoryProvider.value(
      value: repository,
      child: BlocProvider(
        create: (_) => AuthCubit(
          restoreSession: RestoreSession(repository),
          logout: Logout(repository),
          sessionEnds: events.stream,
        )..restore(),
        child: const MarkobApp(),
      ),
    ),
  );
}
