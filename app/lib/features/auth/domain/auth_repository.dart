import 'auth_user.dart';
import 'phone_number.dart';
import 'registration.dart';

/// Every method throws [AuthFailure] when it fails.
abstract interface class AuthRepository {
  Future<AuthUser> registerCustomer(CustomerRegistration registration);

  Future<void> applyAsCompanyAdmin(CompanyApplication application);

  Future<void> resubmitApplication({
    required PhoneNumber phone,
    required String password,
    required CompanyDetails company,
  });

  Future<AuthUser> login(PhoneNumber phone, String password);

  /// The signed-in user, or null when there is no valid session.
  Future<AuthUser?> restoreSession();

  Future<void> logout();

  Future<void> changePassword({
    required String current,
    required String newPassword,
  });

  Future<void> deleteAccount(String password);
}
