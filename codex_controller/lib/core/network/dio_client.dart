import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../auth/secure_token_store.dart';
import 'auth_interceptor.dart';

const String kBaseUrl = 'https://api.openai.com';

Dio createDioClient(SecureTokenStore store) {
  final dio = Dio(
    BaseOptions(
      baseUrl: kBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: Duration.zero, // SSE: no receive timeout
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.add(AuthInterceptor(store, dio));
  dio.interceptors.add(
    LogInterceptor(
      requestBody: false,
      responseBody: false,
      logPrint: (o) => debugPrint('[HTTP] $o'),
    ),
  );

  return dio;
}
