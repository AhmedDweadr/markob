import 'package:dio/dio.dart';

import '../session/session_events.dart';
import '../session/tokens.dart';
import 'auth_interceptor.dart';

Dio createApiClient({
  required String baseUrl,
  required TokenStore tokens,
  required SessionEvents events,
  HttpClientAdapter? adapter,
}) {
  final options = BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    contentType: Headers.jsonContentType,
  );
  final plain = Dio(options);
  final dio = Dio(options);
  if (adapter != null) {
    plain.httpClientAdapter = adapter;
    dio.httpClientAdapter = adapter;
  }
  dio.interceptors.add(
    AuthInterceptor(tokens: tokens, events: events, plain: plain),
  );
  return dio;
}
