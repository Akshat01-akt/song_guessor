import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../constants/app_constants.dart';
import '../storage/secure_storage_service.dart';
import '../utils/app_logger.dart';

/// Configured [Dio] instance shared by every remote data source. Attaches
/// the auth token, transparently refreshes and retries once on a 401, and
/// logs requests/errors; individual data sources should not create their
/// own [Dio] instance.
class DioClient {
  DioClient(this._secureStorage)
    : dio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.apiUrl,
          connectTimeout: AppConstants.networkTimeout,
          receiveTimeout: AppConstants.networkTimeout,
          headers: {'Content-Type': 'application/json'},
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _secureStorage.readAccessToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final isAuthEndpoint = error.requestOptions.path.startsWith(
            ApiConstants.authPrefix,
          );
          if (error.response?.statusCode == 401 && !isAuthEndpoint) {
            final newAccessToken = await _refreshAccessToken();
            if (newAccessToken != null) {
              try {
                final retryOptions = error.requestOptions
                  ..headers['Authorization'] = 'Bearer $newAccessToken';
                return handler.resolve(await dio.fetch(retryOptions));
              } catch (_) {
                // retry failed too — fall through and surface the original error
              }
            }
          }
          AppLogger.e(
            '${error.requestOptions.method} ${error.requestOptions.path} failed',
            error: error,
          );
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;
  final SecureStorageService _secureStorage;

  // Guards concurrent 401s (several requests in flight at once) so only one
  // refresh call happens; the rest await this same future.
  Future<String?>? _refreshing;

  Future<String?> _refreshAccessToken() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<String?> _doRefresh() async {
    final refreshToken = await _secureStorage.readRefreshToken();
    if (refreshToken == null) return null;

    try {
      // A bare Dio, not `dio` — avoids recursing through this interceptor.
      final response = await Dio(
        BaseOptions(baseUrl: dio.options.baseUrl),
      ).post(ApiConstants.refresh, data: {'refresh_token': refreshToken});
      final data = response.data as Map<String, dynamic>;
      final accessToken = data['access_token'] as String;
      await _secureStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: data['refresh_token'] as String,
      );
      return accessToken;
    } on DioException catch (e) {
      // Only drop the session when the server rejects the refresh token —
      // a network error shouldn't log the user out.
      if (e.response?.statusCode == 401) await _secureStorage.clearTokens();
      return null;
    }
  }
}
