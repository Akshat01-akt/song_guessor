import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../domain/models/user_model.dart';

/// `state.value` is the current user, or null when logged out.
/// `state.isLoading` is true only during the initial session-restore check
/// at app startup — login/register do their own local loading state and
/// only touch [state] on success, so a failed attempt doesn't flip the
/// router's splash-screen gate (see app/router/app_router.dart).
class AuthNotifier extends AsyncNotifier<UserModel?> {
  @override
  Future<UserModel?> build() {
    return ref.watch(authRepositoryProvider).restoreSession();
  }

  Future<void> login({required String email, required String password}) async {
    final user = await ref.read(authRepositoryProvider).login(email: email, password: password);
    state = AsyncData(user);
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .register(username: username, email: email, password: password);
    state = AsyncData(user);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, UserModel?>(AuthNotifier.new);
