import 'package:equatable/equatable.dart';

/// Every way an auth action can fail. The repository throws only these.
sealed class AuthFailure extends Equatable implements Exception {
  const AuthFailure();

  @override
  List<Object?> get props => [];
}

final class InvalidCredentials extends AuthFailure {
  const InvalidCredentials();
}

final class PendingApproval extends AuthFailure {
  const PendingApproval();
}

final class ApplicationRejected extends AuthFailure {
  const ApplicationRejected(this.reason);

  final String? reason;

  @override
  List<Object?> get props => [reason];
}

final class ApplicationNotRejected extends AuthFailure {
  const ApplicationNotRejected();
}

final class AccountSuspended extends AuthFailure {
  const AccountSuspended();
}

final class RoleNotSupported extends AuthFailure {
  const RoleNotSupported();
}

final class PhoneTaken extends AuthFailure {
  const PhoneTaken();
}

final class WrongPassword extends AuthFailure {
  const WrongPassword();
}

final class InvalidInput extends AuthFailure {
  const InvalidInput();
}

final class TooManyAttempts extends AuthFailure {
  const TooManyAttempts();
}

final class SessionExpired extends AuthFailure {
  const SessionExpired();
}

final class NetworkFailure extends AuthFailure {
  const NetworkFailure();
}

final class ServerFailure extends AuthFailure {
  const ServerFailure();
}
