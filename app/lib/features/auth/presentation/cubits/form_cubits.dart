import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/auth_failure.dart';
import '../../domain/auth_use_cases.dart';
import '../../domain/auth_user.dart';
import '../../domain/phone_number.dart';
import '../../domain/registration.dart';

sealed class SubmitState<T> extends Equatable {
  const SubmitState();

  @override
  List<Object?> get props => [];
}

final class SubmitIdle<T> extends SubmitState<T> {
  const SubmitIdle();
}

final class Submitting<T> extends SubmitState<T> {
  const Submitting();
}

final class SubmitFailed<T> extends SubmitState<T> {
  const SubmitFailed(this.failure);

  final AuthFailure failure;

  @override
  List<Object?> get props => [failure];
}

final class SubmitDone<T> extends SubmitState<T> {
  const SubmitDone(this.value);

  final T value;

  @override
  List<Object?> get props => [value];
}

/// Runs one action at a time and reports its outcome.
abstract class SubmitCubit<T> extends Cubit<SubmitState<T>> {
  SubmitCubit() : super(SubmitIdle<T>());

  Future<void> run(Future<T> Function() action) async {
    if (state is Submitting<T>) return;
    emit(Submitting<T>());
    try {
      final value = await action();
      if (!isClosed) emit(SubmitDone<T>(value));
    } on AuthFailure catch (failure) {
      if (!isClosed) emit(SubmitFailed<T>(failure));
    }
  }
}

class LoginCubit extends SubmitCubit<AuthUser> {
  LoginCubit(this._login);

  final Login _login;

  Future<void> submit(PhoneNumber phone, String password) =>
      run(() => _login(phone, password));
}

/// Done with the user for a customer, or null for a company application.
class RegisterCubit extends SubmitCubit<AuthUser?> {
  RegisterCubit(this._registerCustomer, this._applyAsCompanyAdmin);

  final RegisterCustomer _registerCustomer;
  final ApplyAsCompanyAdmin _applyAsCompanyAdmin;

  Future<void> registerCustomer(CustomerRegistration registration) =>
      run(() => _registerCustomer(registration));

  Future<void> apply(CompanyApplication application) => run(() async {
    await _applyAsCompanyAdmin(application);
    return null;
  });
}

class ResubmitCubit extends SubmitCubit<void> {
  ResubmitCubit(this._resubmit);

  final ResubmitApplication _resubmit;

  Future<void> submit({
    required PhoneNumber phone,
    required String password,
    required CompanyDetails company,
  }) =>
      run(() => _resubmit(phone: phone, password: password, company: company));
}

class ChangePasswordCubit extends SubmitCubit<void> {
  ChangePasswordCubit(this._changePassword);

  final ChangePassword _changePassword;

  Future<void> submit({required String current, required String newPassword}) =>
      run(() => _changePassword(current: current, newPassword: newPassword));
}

class DeleteAccountCubit extends SubmitCubit<void> {
  DeleteAccountCubit(this._deleteAccount);

  final DeleteAccount _deleteAccount;

  Future<void> submit(String password) => run(() => _deleteAccount(password));
}
