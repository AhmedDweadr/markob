import '../../../core/session/tokens.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import '../domain/phone_number.dart';
import '../domain/registration.dart';
import 'auth_api.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._api, this._tokens);

  final AuthApi _api;
  final TokenStore _tokens;

  @override
  Future<AuthUser> registerCustomer(CustomerRegistration registration) async {
    final session = await _api.registerCustomer(registration);
    await _tokens.save(session.tokens);
    return session.user;
  }

  @override
  Future<void> applyAsCompanyAdmin(CompanyApplication application) =>
      _api.applyAsCompanyAdmin(application);

  @override
  Future<void> resubmitApplication({
    required PhoneNumber phone,
    required String password,
    required CompanyDetails company,
  }) => _api.resubmitApplication(phone, password, company);

  @override
  Future<AuthUser> login(PhoneNumber phone, String password) async {
    final session = await _api.login(phone, password);
    await _tokens.save(session.tokens);
    return session.user;
  }

  @override
  Future<AuthUser?> restoreSession() async {
    if (await _tokens.read() == null) return null;
    try {
      return await _api.me();
    } on SessionExpired {
      await _tokens.clear();
      return null;
    } on AccountSuspended {
      return null;
    }
  }

  @override
  Future<void> logout() async {
    final tokens = await _tokens.read();
    if (tokens == null) return;
    try {
      await _api.logout(tokens.refresh);
    } on AuthFailure {
      // Signing out on this device must work even when the server cannot
      // be reached; the refresh token then expires on its own.
    } finally {
      await _tokens.clear();
    }
  }

  @override
  Future<void> changePassword({
    required String current,
    required String newPassword,
  }) => _api.changePassword(current, newPassword);

  @override
  Future<void> deleteAccount(String password) async {
    await _api.deleteAccount(password);
    await _tokens.clear();
  }
}
