import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../domain/models/user_model.dart';
import 'auth_api.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(authApiProvider),
    ref.watch(secureStorageServiceProvider),
    ref.watch(localStorageServiceProvider),
  ),
);

class AuthRepository {
  AuthRepository(this._api, this._secureStorage, this._localStorage);

  final AuthApi _api;
  final SecureStorageService _secureStorage;
  final LocalStorageService _localStorage;

  Future<UserModel> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final tokens = await _api.register(username: username, email: email, password: password);
    await _secureStorage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    return _fetchAndCacheUser();
  }

  Future<UserModel> login({required String email, required String password}) async {
    final tokens = await _api.login(email: email, password: password);
    await _secureStorage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    return _fetchAndCacheUser();
  }

  /// Called once at app startup. Never throws — any failure just means
  /// "treat as logged out", since there's no user-facing action to take on
  /// a session-restore error before the app has even shown a screen.
  ///
  /// Only a server-side auth rejection logs the user out. Network errors,
  /// timeouts and 5xx keep them signed in with the cached user, so a flaky
  /// connection or a backend that's still starting doesn't bounce them to
  /// the login screen.
  Future<UserModel?> restoreSession() async {
    try {
      final accessToken = await _secureStorage.readAccessToken();
      if (accessToken == null) return null;

      try {
        return await _fetchAndCacheUser();
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) return _cachedUser();
        final refreshed = await _tryRefresh();
        if (refreshed == null) return _cachedUser();
        if (!refreshed) return null;
        return await _fetchAndCacheUser();
      }
    } catch (_) {
      return _cachedUser();
    }
  }

  Future<UserModel> _fetchAndCacheUser() async {
    final user = await _api.getCurrentUser();
    await _localStorage.setString(StorageKeys.currentUser, jsonEncode(user.toJson()));
    return user;
  }

  UserModel? _cachedUser() {
    final json = _localStorage.getString(StorageKeys.currentUser);
    if (json == null) return null;
    return UserModel.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  /// true = refreshed, false = server rejected the refresh token (tokens
  /// cleared), null = couldn't reach the server (tokens kept).
  Future<bool?> _tryRefresh() async {
    final refreshToken = await _secureStorage.readRefreshToken();
    if (refreshToken == null) return false;
    try {
      final tokens = await _api.refresh(refreshToken: refreshToken);
      await _secureStorage.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) return null;
      await _secureStorage.clearTokens();
      await _localStorage.remove(StorageKeys.currentUser);
      return false;
    }
  }

  /// Emails a 6-digit reset code. Succeeds even for unregistered emails —
  /// the backend doesn't reveal which addresses have accounts.
  Future<void> requestPasswordReset({required String email}) =>
      _api.forgotPassword(email: email);

  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) => _api.resetPassword(email: email, otp: otp, newPassword: newPassword);

  Future<void> logout() async {
    final refreshToken = await _secureStorage.readRefreshToken();
    if (refreshToken != null) {
      try {
        await _api.logout(refreshToken: refreshToken);
      } catch (_) {
        // best-effort — the token is cleared locally regardless
      }
    }
    await _secureStorage.clearTokens();
    await _localStorage.remove(StorageKeys.currentUser);
  }
}
