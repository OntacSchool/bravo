import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureTokenStore {
  SecureTokenStore()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
          iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
        );

  final FlutterSecureStorage _storage;

  static const _keyAccess = 'codex_access_token';
  static const _keyRefresh = 'codex_refresh_token';
  static const _keyEmail = 'codex_user_email';
  static const _keySubscriptionTier = 'codex_subscription_tier';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: _keyAccess, value: accessToken),
      _storage.write(key: _keyRefresh, value: refreshToken),
    ]);
  }

  Future<String?> getAccessToken() => _storage.read(key: _keyAccess);
  Future<String?> getRefreshToken() => _storage.read(key: _keyRefresh);

  Future<void> saveUserInfo({
    required String email,
    required String subscriptionTier,
  }) async {
    await Future.wait([
      _storage.write(key: _keyEmail, value: email),
      _storage.write(key: _keySubscriptionTier, value: subscriptionTier),
    ]);
  }

  Future<String?> getUserEmail() => _storage.read(key: _keyEmail);
  Future<String?> getSubscriptionTier() =>
      _storage.read(key: _keySubscriptionTier);

  Future<bool> hasValidSession() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> clear() async {
    await _storage.deleteAll();
  }
}
