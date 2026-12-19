import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/session/session_events.dart';
import '../../domain/auth_failure.dart';
import '../../domain/auth_use_cases.dart';
import '../../domain/auth_user.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

final class AuthChecking extends AuthState {
  const AuthChecking();
}

/// The saved session could not be checked, usually because there is no
/// connection. The user is not signed out, so a retry can restore it.
final class AuthRestoreFailed extends AuthState {
  const AuthRestoreFailed();
}

final class Authenticated extends AuthState {
  const Authenticated(this.user);

  final AuthUser user;

  @override
  List<Object?> get props => [user];
}

final class Unauthenticated extends AuthState {
  const Unauthenticated({this.notice});

  /// Why the session ended, when it was not the user's choice.
  final AuthFailure? notice;

  @override
  List<Object?> get props => [notice];
}

/// The session for the whole app.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required this._restoreSession,
    required this._logout,
    required Stream<SessionEnd> sessionEnds,
  }) : super(const AuthChecking()) {
    _sessionEnds = sessionEnds.listen(
      (reason) => emit(
        Unauthenticated(
          notice: reason == SessionEnd.suspended
              ? const AccountSuspended()
              : const SessionExpired(),
        ),
      ),
    );
  }

  final RestoreSession _restoreSession;
  final Logout _logout;
  late final StreamSubscription<SessionEnd> _sessionEnds;

  Future<void> restore() async {
    emit(const AuthChecking());
    try {
      final user = await _restoreSession();
      // A session event may already have signed out, with its notice.
      if (state is! AuthChecking) return;
      emit(user == null ? const Unauthenticated() : Authenticated(user));
    } on AuthFailure {
      if (state is AuthChecking) emit(const AuthRestoreFailed());
    }
  }

  void signedIn(AuthUser user) => emit(Authenticated(user));

  /// After the account is deleted; the repository already cleared tokens.
  void signedOut() => emit(const Unauthenticated());

  bool _signingOut = false;

  Future<void> logout() async {
    if (_signingOut) return;
    _signingOut = true;
    try {
      await _logout();
    } finally {
      _signingOut = false;
    }
    emit(const Unauthenticated());
  }

  @override
  Future<void> close() async {
    await _sessionEnds.cancel();
    return super.close();
  }
}
