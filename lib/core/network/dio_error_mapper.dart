import 'package:dio/dio.dart';

/// Backend errors come back as `{"detail": "..."}` (FastAPI's default
/// HTTPException shape). Falls back to a generic message for anything else
/// (timeouts, no connection, unexpected shapes).
String mapErrorToMessage(Object error) {
  if (error is DioException) {
    final detail = error.response?.data is Map ? error.response!.data['detail'] : null;
    if (detail is String) return detail;
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return "You're offline. Check your connection and try again.";
    }
  }
  return 'Something went wrong. Please try again.';
}
