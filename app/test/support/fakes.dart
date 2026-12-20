import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:markob/core/session/tokens.dart';
import 'package:markob/features/auth/domain/auth_failure.dart';
import 'package:markob/features/auth/domain/auth_repository.dart';
import 'package:markob/features/auth/domain/auth_user.dart';
import 'package:markob/features/auth/domain/phone_number.dart';
import 'package:markob/features/auth/domain/registration.dart';

typedef Json = Map<String, dynamic>;

/// Example bodies straight from `api/openapi.json`, so the tests break
/// when the app and the contract disagree.
class Contract {
  static final Json _spec =
      jsonDecode(File('../api/openapi.json').readAsStringSync()) as Json;

  static Json example(String path, String method, int status, String name) =>
      exampleValue(path, method, status, name) as Json;

  /// For an example that is not an object, like the governorates array.
  static Object exampleValue(
    String path,
    String method,
    int status,
    String name,
  ) {
    final response = _spec['paths'][path][method]['responses']['$status'];
    final examples = response['content']['application/json']['examples'];
    return examples[name]['value'] as Object;
  }

  static List<String> exampleNames(String path, String method, int status) {
    final response = _spec['paths'][path][method]['responses']['$status'];
    return (response['content']['application/json']['examples'] as Json).keys
        .toList();
  }
}

class Reply {
  const Reply(this.status, [this.body]);

  final int status;
  final Object? body;
}

/// Answers requests in memory and remembers what was sent.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.handler);

  Future<Reply> Function(RequestOptions request) handler;
  final requests = <RequestOptions>[];
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final reply = await handler(options);
    return ResponseBody.fromString(
      reply.body == null ? '' : jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class MemoryTokens implements TokenStore {
  MemoryTokens([this.tokens]);

  Tokens? tokens;

  @override
  Future<Tokens?> read() async => tokens;

  @override
  Future<void> save(Tokens tokens) async => this.tokens = tokens;

  @override
  Future<void> clear() async => tokens = null;

  @override
  Future<bool> replace(String refresh, Tokens next) async {
    if (tokens?.refresh != refresh) return false;
    tokens = next;
    return true;
  }
}

final customer = AuthUser(
  id: 1,
  fullName: 'منى حسن',
  phone: PhoneNumber.tryParse('01012345678')!,
  role: UserRole.customer,
);

/// A repository whose answers each test sets.
class FakeAuthRepository implements AuthRepository {
  AuthUser? restored;
  AuthFailure? failure;
  AuthUser user = customer;
  int logouts = 0;

  Future<T> _answer<T>(T value) async {
    if (failure case final f?) throw f;
    return value;
  }

  /// When set, restoring waits for it.
  Future<void>? restoreGate;

  @override
  Future<AuthUser?> restoreSession() async {
    await restoreGate;
    return _answer(restored);
  }

  @override
  Future<AuthUser> login(PhoneNumber phone, String password) => _answer(user);

  @override
  Future<AuthUser> registerCustomer(CustomerRegistration registration) =>
      _answer(user);

  @override
  Future<void> applyAsCompanyAdmin(CompanyApplication application) =>
      _answer(null);

  @override
  Future<void> resubmitApplication({
    required PhoneNumber phone,
    required String password,
    required CompanyDetails company,
  }) => _answer(null);

  @override
  Future<void> logout() async {
    logouts++;
    await Future<void>.delayed(Duration.zero);
  }

  @override
  Future<void> changePassword({
    required String current,
    required String newPassword,
  }) => _answer(null);

  @override
  Future<void> deleteAccount(String password) => _answer(null);
}
