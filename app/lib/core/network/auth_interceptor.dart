import 'package:dio/dio.dart';

import '../session/session_events.dart';
import '../session/tokens.dart';

const _publicKey = 'public';

/// For requests that must never carry a token: login, register, refresh,
/// logout.
const publicRequest = {_publicKey: true};

/// Queued, so requests that fail together with an expired token wait for
/// one refresh instead of each starting their own.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this._tokens,
    required this._events,
    required this._plain,
  });

  final TokenStore _tokens;
  final SessionEvents _events;

  /// Same server, no interceptors: used for refresh and retries.
  final Dio _plain;

  /// The access token the last refresh replaced. A request that failed
  /// with it can be retried with the new one; any older token belongs to
  /// a session that has ended.
  String? _replaced;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[_publicKey] != true && _isOurServer(options)) {
      final tokens = await _tokens.read();
      if (tokens != null) _authorize(options, tokens.access);
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      final response = await _retryWithFreshToken(err);
      response == null ? handler.next(err) : handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// The reply of the retried request, or null when it cannot be retried.
  Future<Response<dynamic>?> _retryWithFreshToken(DioException err) async {
    final request = err.requestOptions;
    final sent = request.headers['Authorization'] as String?;
    if (sent == null) return null;
    if (_isSuspended(err)) {
      await _end(SessionEnd.suspended);
      return null;
    }
    if (err.response?.statusCode != 401) return null;

    final current = await _tokens.read();
    if (current == null) return null;

    final String? access;
    if (sent == 'Bearer ${current.access}') {
      access = await _refresh(current);
    } else if (sent == 'Bearer $_replaced') {
      access = current.access;
    } else {
      access = null;
    }
    if (access == null) return null;

    _authorize(request, access);
    try {
      return await _plain.fetch(request);
    } on DioException catch (retryError) {
      if (_isSuspended(retryError)) await _end(SessionEnd.suspended);
      rethrow;
    }
  }

  /// The new access token, or null when the session ended.
  Future<String?> _refresh(Tokens current) async {
    final Response<Map<String, dynamic>> response;
    try {
      response = await _plain.post(
        '/auth/refresh',
        data: {'refresh_token': current.refresh},
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401) await _end(SessionEnd.expired);
      if (status == 403) await _end(SessionEnd.suspended);
      if (status == 401 || status == 403) return null;
      rethrow;
    }
    final body = response.data!;
    final next = Tokens(
      access: body['access_token'] as String,
      refresh: body['refresh_token'] as String,
    );
    // Signed out while the refresh was running.
    if (!await _tokens.replace(current.refresh, next)) return null;
    _replaced = current.access;
    return next.access;
  }

  Future<void> _end(SessionEnd reason) async {
    await _tokens.clear();
    _events.end(reason);
  }

  bool _isOurServer(RequestOptions options) =>
      options.uri.origin == Uri.parse(_plain.options.baseUrl).origin;

  static void _authorize(RequestOptions options, String access) =>
      options.headers['Authorization'] = 'Bearer $access';

  static bool _isSuspended(DioException err) {
    final data = err.response?.data;
    return err.response?.statusCode == 403 &&
        data is Map &&
        data['code'] == 'ACCOUNT_SUSPENDED';
  }
}
