import 'package:dio/dio.dart';

/// Typed API error matching the server's unified `{ error: { code, message, details? } }` contract.
class ApiException implements Exception {
  const ApiException({
    this.statusCode,
    required this.code,
    required this.message,
    this.details = const [],
  });

  final int? statusCode;
  final String code;
  final String message;
  final List<Object?> details;

  bool get isUpdateRequired =>
      statusCode == 426 || code == 'APP_UPDATE_REQUIRED';

  factory ApiException.fromResponse({
    required int? statusCode,
    required Object? data,
    String fallbackMessage = 'Request failed',
  }) {
    if (data is Map) {
      final errorObj = data['error'];
      if (errorObj is Map) {
        final code = errorObj['code']?.toString() ??
            _defaultCodeForStatus(statusCode);
        final message = errorObj['message']?.toString() ?? fallbackMessage;
        final rawDetails = errorObj['details'];
        final details = rawDetails is List
            ? List<Object?>.unmodifiable(rawDetails)
            : const <Object?>[];
        return ApiException(
          statusCode: statusCode,
          code: code,
          message: message,
          details: details,
        );
      }
    }
    return ApiException(
      statusCode: statusCode,
      code: _defaultCodeForStatus(statusCode),
      message: fallbackMessage,
    );
  }

  factory ApiException.fromDioException(DioException exception) {
    final wrapped = exception.error;
    if (wrapped is ApiException) {
      return wrapped;
    }
    return ApiException.fromResponse(
      statusCode: exception.response?.statusCode,
      data: exception.response?.data,
      fallbackMessage: exception.message ?? 'Network error',
    );
  }

  static String _defaultCodeForStatus(int? statusCode) {
    return switch (statusCode) {
      400 => 'BAD_REQUEST',
      401 => 'UNAUTHENTICATED',
      403 => 'FORBIDDEN',
      404 => 'NOT_FOUND',
      409 => 'CONFLICT',
      422 => 'VALIDATION_FAILED',
      426 => 'APP_UPDATE_REQUIRED',
      429 => 'RATE_LIMITED',
      _ => 'INTERNAL_ERROR',
    };
  }

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, code: $code, message: $message)';
}
