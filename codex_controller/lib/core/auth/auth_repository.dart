import 'package:dio/dio.dart';
import 'secure_token_store.dart';

class AuthResult {
  const AuthResult({
    required this.email,
    required this.subscriptionTier,
  });

  final String email;
  final String subscriptionTier;
}

class AuthRepository {
  AuthRepository(this._dio, this._store);

  final Dio _dio;
  final SecureTokenStore _store;

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
      options: Options(headers: {'Authorization': null}),
    );

    final data = response.data!;
    await _store.saveTokens(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
    );

    final tier = data['subscription_tier'] as String? ?? 'free';
    await _store.saveUserInfo(email: email, subscriptionTier: tier);

    return AuthResult(email: email, subscriptionTier: tier);
  }

  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } finally {
      await _store.clear();
    }
  }

  Future<bool> hasValidSession() => _store.hasValidSession();
  Future<String?> getUserEmail() => _store.getUserEmail();
  Future<String?> getSubscriptionTier() => _store.getSubscriptionTier();
}
