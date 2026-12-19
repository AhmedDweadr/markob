import '../../../core/session/tokens.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_user.dart';
import '../domain/phone_number.dart';
import '../domain/registration.dart';

typedef Json = Map<String, dynamic>;

/// The `Session` object of the contract.
({Tokens tokens, AuthUser user}) sessionFromJson(Json json) => (
  tokens: Tokens(
    access: json['access_token'] as String,
    refresh: json['refresh_token'] as String,
  ),
  user: userFromJson(json['user'] as Json),
);

AuthUser userFromJson(Json json) {
  final phone = PhoneNumber.tryParse(json['mobile_number'] as String);
  if (phone == null) throw const ServerFailure();
  return AuthUser(
    id: json['id'] as int,
    fullName: json['full_name'] as String,
    phone: phone,
    role: switch (json['role']) {
      'CUSTOMER' => UserRole.customer,
      'COMPANY_ADMIN' => UserRole.companyAdmin,
      'PLATFORM_ADMIN' => UserRole.platformAdmin,
      _ => throw const RoleNotSupported(),
    },
    companyId: json['company_id'] as int?,
  );
}

Json companyToJson(CompanyDetails company) => {
  'company_name': company.name,
  'contact_mobile': company.contactMobile?.value,
  'contact_email': company.email,
};

/// Maps an `Error.code` from the contract to its failure.
AuthFailure failureFromCode(String? code, Json body) => switch (code) {
  'INVALID_CREDENTIALS' => const InvalidCredentials(),
  'APPLICATION_PENDING' => const PendingApproval(),
  'APPLICATION_REJECTED' => ApplicationRejected(
    body['rejection_reason'] as String?,
  ),
  'APPLICATION_NOT_REJECTED' => const ApplicationNotRejected(),
  'ACCOUNT_SUSPENDED' => const AccountSuspended(),
  'ROLE_NOT_SUPPORTED' => const RoleNotSupported(),
  'PHONE_TAKEN' => const PhoneTaken(),
  'WRONG_CURRENT_PASSWORD' || 'WRONG_PASSWORD' => const WrongPassword(),
  'VALIDATION_FAILED' => const InvalidInput(),
  'TOO_MANY_ATTEMPTS' => const TooManyAttempts(),
  'INVALID_REFRESH_TOKEN' || 'UNAUTHENTICATED' => const SessionExpired(),
  _ => const ServerFailure(),
};
