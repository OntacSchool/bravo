import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_client.dart';
import 'auth_repository.dart';
import 'secure_token_store.dart';

final secureTokenStoreProvider = Provider<SecureTokenStore>(
  (_) => SecureTokenStore(),
);

final dioProvider = Provider<Dio>(
  (ref) => createDioClient(ref.read(secureTokenStoreProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.read(dioProvider),
    ref.read(secureTokenStoreProvider),
  ),
);

class AuthUser {
  const AuthUser({required this.email, required this.subscriptionTier});

  final String email;
  final String subscriptionTier;
}

sealed class AuthStateValue {
  const AuthStateValue();
}

class AuthLoading extends AuthStateValue {
  const AuthLoading();
}

class AuthAuthenticated extends AuthStateValue {
  const AuthAuthenticated(this.user);
  final AuthUser user;
}

class AuthUnauthenticated extends AuthStateValue {
  const AuthUnauthenticated([this.error]);
  final String? error;
}

class AuthNotifier extends AsyncNotifier<AuthStateValue> {
  @override
  Future<AuthStateValue> build() async {
    final repo = ref.read(authRepositoryProvider);
    final valid = await repo.hasValidSession();
    if (!valid) return const AuthUnauthenticated();

    final email = await repo.getUserEmail() ?? '';
    final tier = await repo.getSubscriptionTier() ?? 'free';
    return AuthAuthenticated(AuthUser(email: email, subscriptionTier: tier));
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(authRepositoryProvider);
      final result = await repo.login(email: email, password: password);
      return AuthAuthenticated(
        AuthUser(email: result.email, subscriptionTier: result.subscriptionTier),
      );
    });
    if (state.hasError) {
      state = AsyncValue.data(AuthUnauthenticated(state.error.toString()));
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncValue.data(AuthUnauthenticated());
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthStateValue>(
  AuthNotifier.new,
);
