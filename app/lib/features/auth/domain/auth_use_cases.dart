import 'auth_repository.dart';
import 'auth_user.dart';
import 'phone_number.dart';
import 'registration.dart';

class RegisterCustomer {
  const RegisterCustomer(this._repository);
  final AuthRepository _repository;

  Future<AuthUser> call(CustomerRegistration registration) =>
      _repository.registerCustomer(registration);
}

class ApplyAsCompanyAdmin {
  const ApplyAsCompanyAdmin(this._repository);
  final AuthRepository _repository;

  Future<void> call(CompanyApplication application) =>
      _repository.applyAsCompanyAdmin(application);
}

class ResubmitApplication {
  const ResubmitApplication(this._repository);
  final AuthRepository _repository;

  Future<void> call({
    required PhoneNumber phone,
    required String password,
    required CompanyDetails company,
  }) => _repository.resubmitApplication(
    phone: phone,
    password: password,
    company: company,
  );
}

class Login {
  const Login(this._repository);
  final AuthRepository _repository;

  Future<AuthUser> call(PhoneNumber phone, String password) =>
      _repository.login(phone, password);
}

class RestoreSession {
  const RestoreSession(this._repository);
  final AuthRepository _repository;

  Future<AuthUser?> call() => _repository.restoreSession();
}

class Logout {
  const Logout(this._repository);
  final AuthRepository _repository;

  Future<void> call() => _repository.logout();
}

class ChangePassword {
  const ChangePassword(this._repository);
  final AuthRepository _repository;

  Future<void> call({required String current, required String newPassword}) =>
      _repository.changePassword(current: current, newPassword: newPassword);
}

class DeleteAccount {
  const DeleteAccount(this._repository);
  final AuthRepository _repository;

  Future<void> call(String password) => _repository.deleteAccount(password);
}
