import 'package:dio/dio.dart';

import '../../../core/config.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/session/tokens.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_user.dart';
import '../domain/phone_number.dart';
import '../domain/registration.dart';
import 'auth_json.dart';

/// The auth endpoints of `api/openapi.json`. Throws only [AuthFailure].
class AuthApi {
  const AuthApi(this._dio);

  final Dio _dio;

  static final _public = Options(extra: publicRequest);

  Future<({Tokens tokens, AuthUser user})> registerCustomer(
    CustomerRegistration r,
  ) => _call(() async {
    final res = await _dio.post<Json>(
      '/auth/register/customer',
      options: _public,
      data: {
        'full_name': r.fullName,
        'mobile_number': r.phone.value,
        'password': r.password,
        'accepted_terms_version': AppConfig.termsVersion,
      },
    );
    return sessionFromJson(res.data!);
  });

  Future<void> applyAsCompanyAdmin(CompanyApplication a) => _call(
    () => _dio.post<void>(
      '/auth/register/company',
      options: _public,
      data: {
        'full_name': a.fullName,
        'mobile_number': a.phone.value,
        'password': a.password,
        ...companyToJson(a.company),
        'accepted_terms_version': AppConfig.termsVersion,
      },
    ),
  );

  Future<void> resubmitApplication(
    PhoneNumber phone,
    String password,
    CompanyDetails company,
  ) => _call(
    () => _dio.post<void>(
      '/auth/register/company/resubmit',
      options: _public,
      data: {
        'mobile_number': phone.value,
        'password': password,
        ...companyToJson(company),
      },
    ),
  );

  Future<({Tokens tokens, AuthUser user})> login(
    PhoneNumber phone,
    String password,
  ) => _call(() async {
    final res = await _dio.post<Json>(
      '/auth/login',
      options: _public,
      data: {'mobile_number': phone.value, 'password': password},
    );
    return sessionFromJson(res.data!);
  });

  Future<AuthUser> me() => _call(() async {
    final res = await _dio.get<Json>('/auth/me');
    return userFromJson(res.data!);
  });

  Future<void> logout(String refreshToken) => _call(
    () => _dio.post<void>(
      '/auth/logout',
      options: _public,
      data: {'refresh_token': refreshToken},
    ),
  );

  Future<void> changePassword(String current, String newPassword) => _call(
    () => _dio.put<void>(
      '/auth/password',
      data: {'current_password': current, 'new_password': newPassword},
    ),
  );

  Future<void> deleteAccount(String password) => _call(
    () => _dio.delete<void>('/auth/account', data: {'password': password}),
  );

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      final body = e.response?.data;
      if (body is Json) throw failureFromCode(body['code'] as String?, body);
      throw e.response == null ? const NetworkFailure() : const ServerFailure();
    } on TypeError {
      // The server sent a body that does not match the contract.
      throw const ServerFailure();
    }
  }
}
