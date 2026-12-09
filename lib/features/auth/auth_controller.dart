import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/app_state.dart';
import '../../core/providers.dart';
import 'auth_models.dart';
import 'auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStoreProvider),
  ),
);

/// `null` = signed out. Loading while the stored session is restored.
class AuthController extends AsyncNotifier<AuthUser?> {
  @override
  Future<AuthUser?> build() async {
    Future.microtask(
      () => ref.read(sessionExpiredProvider.notifier).state = () {
        state = const AsyncData(null);
        ref.read(sessionExpiredNoticeProvider.notifier).state = true;
      },
    );
    try {
      return await ref.read(authRepositoryProvider).restore();
    } on ApiException {
      return null;
    }
  }

  Future<void> _run(Future<AuthUser> Function(AuthRepository r) f) async {
    final user = await f(ref.read(authRepositoryProvider));
    state = AsyncData(user);
  }

  Future<void> login(String email, String password) =>
      _run((r) => r.login(email, password));

  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) => _run(
    (r) => r.register(
      firstName: firstName,
      lastName: lastName,
      email: email,
      password: password,
    ),
  );

  Future<void> google() => _run((r) => r.signInWithGoogle());
  Future<void> apple() => _run((r) => r.signInWithApple());

  Future<void> deleteAccount({String? password}) async {
    await ref.read(authRepositoryProvider).deleteAccount(password: password);
    state = const AsyncData(null);
  }

  /// After a profile change the server returns the full user: keep it.
  void setUser(AuthUser user) => state = AsyncData(user);

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}

final authProvider = AsyncNotifierProvider<AuthController, AuthUser?>(
  AuthController.new,
);
