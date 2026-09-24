import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../domain/models/user_model.dart';
import 'auth_tokens.dart';

final authApiProvider = Provider<AuthApi>((ref) => AuthApi(ref.watch(dioClientProvider).dio));

class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  Future<AuthTokens> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      ApiConstants.register,
      data: {'username': username, 'email': email, 'password': password},
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AuthTokens> login({required String email, required String password}) async {
    final response = await _dio.post(
      ApiConstants.login,
      data: {'email': email, 'password': password},
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AuthTokens> refresh({required String refreshToken}) async {
    final response = await _dio.post(
      ApiConstants.refresh,
      data: {'refresh_token': refreshToken},
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout({required String refreshToken}) {
    return _dio.post(ApiConstants.logout, data: {'refresh_token': refreshToken});
  }

  Future<void> forgotPassword({required String email}) {
    return _dio.post(ApiConstants.forgotPassword, data: {'email': email});
  }

  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) {
    return _dio.post(
      ApiConstants.resetPassword,
      data: {'email': email, 'otp': otp, 'new_password': newPassword},
    );
  }

  Future<UserModel> getCurrentUser() async {
    final response = await _dio.get(ApiConstants.currentUser);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }
}
