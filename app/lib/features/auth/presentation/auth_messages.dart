import '../../../l10n/app_localizations.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_user.dart';

String failureText(AppLocalizations l, AuthFailure failure) =>
    switch (failure) {
      InvalidCredentials() => l.invalidCredentials,
      PendingApproval() => l.pendingTitle,
      ApplicationRejected() => l.rejectedTitle,
      ApplicationNotRejected() => l.applicationNotRejected,
      AccountSuspended() => l.accountSuspended,
      RoleNotSupported() => l.roleNotSupported,
      PhoneTaken() => l.phoneTaken,
      WrongPassword() => l.wrongPassword,
      InvalidInput() => l.invalidInput,
      TooManyAttempts() => l.tooManyAttempts,
      SessionExpired() => l.sessionExpired,
      NetworkFailure() => l.networkFailure,
      ServerFailure() => l.serverFailure,
    };

String roleText(AppLocalizations l, UserRole role) => switch (role) {
  UserRole.customer => l.customer,
  UserRole.companyAdmin => l.companyAdmin,
  UserRole.platformAdmin => l.platformAdmin,
};
