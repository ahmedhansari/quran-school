import 'package:dio/dio.dart';

import 'api_config.dart';
import 'api_error.dart';
import 'token_store.dart';

/// Attaches required API headers and performs single-flight token rotation on `401`.
///
/// Uses [QueuedInterceptor] so concurrent `401` responses serialize safely and
/// never send a rotated refresh token twice (which triggers server family revocation).
class _LeaseUnavailable implements Exception {}

class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this.config,
    required this.tokenStore,
    required this.dio,
    required this.refreshDio,
    required this.onSessionExpired,
    this.onDeviceRevoked,
  });

  static const String _retriedKey = '__quran_school_retried__';
  static const Set<String> _publicAuthPaths = {
    '/auth/login',
    '/auth/refresh',
    '/auth/logout',
    '/auth/link-code/redeem',
    '/auth/setup-code/redeem',
  };

  final ApiConfig config;
  final TokenStore tokenStore;
  final Dio dio;
  final Dio refreshDio;
  final Future<void> Function() onSessionExpired;

  /// NFR-013: the school withdrew this device.
  final Future<void> Function()? onDeviceRevoked;

  Future<TokenPair?>? _inFlightRefresh;

  bool _isPublicAuthPath(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return _publicAuthPaths.any(normalized.endsWith);
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['X-App-Version'] = config.appVersion;
    options.headers['X-Device-Id'] = await config.deviceIdProvider();

    final schoolId = await config.schoolIdProvider?.call();
    if (schoolId != null && schoolId.isNotEmpty) {
      options.headers['X-School-Id'] = schoolId;
    }

    if (!_isPublicAuthPath(options.path)) {
      final accessToken = await tokenStore.readAccessToken();
      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final requestOptions = err.requestOptions;
    final alreadyRetried = requestOptions.extra[_retriedKey] == true;

    if (statusCode != 401 ||
        alreadyRetried ||
        _isPublicAuthPath(requestOptions.path)) {
      handler.next(err);
      return;
    }

    final failedAuthHeader = requestOptions.headers['Authorization'] as String?;
    final currentAccess = await tokenStore.readAccessToken();

    // Another queued request already rotated the token while this request waited.
    if (currentAccess != null &&
        currentAccess.isNotEmpty &&
        failedAuthHeader != 'Bearer $currentAccess') {
      await _retryRequest(requestOptions, currentAccess, handler);
      return;
    }

    final TokenPair? refreshed;
    try {
      refreshed = await _refreshSingleFlight(currentAccess);
    } on _LeaseUnavailable {
      // The other process is still renewing: fail this request, keep the session, try again later.
      handler.next(err);
      return;
    }
    if (refreshed == null) {
      await tokenStore.clear();
      await onSessionExpired();
      handler.next(err.copyWith(error: ApiException.fromDioException(err)));
      return;
    }

    await _retryRequest(requestOptions, refreshed.accessToken, handler);
  }

  Future<TokenPair?> _refreshSingleFlight(String? staleAccess) {
    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }
    final future = _performRefresh(staleAccess);
    _inFlightRefresh = future;
    future.whenComplete(() {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    });
    return future;
  }

  /// Distinguishes this client from the other process that shares the token store.
  final String _owner =
      '${DateTime.now().microsecondsSinceEpoch}-${identityHashCode(Object())}';

  Future<TokenPair?> _performRefresh(String? staleAccess) async {
    final leased = await tokenStore.acquireRefreshLease(_owner);
    try {
      // Another process renewed the session while this one waited: use its pair, never refresh twice.
      final access = await tokenStore.readAccessToken();
      final refresh = await tokenStore.readRefreshToken();
      if (leased &&
          access != null &&
          access.isNotEmpty &&
          refresh != null &&
          access != staleAccess) {
        return TokenPair(accessToken: access, refreshToken: refresh);
      }
      if (!leased) throw _LeaseUnavailable();
      return await _refreshWithToken();
    } finally {
      if (leased) {
        await tokenStore.releaseRefreshLease(_owner);
      }
    }
  }

  Future<TokenPair?> _refreshWithToken() async {
    final refreshToken = await tokenStore.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    try {
      final deviceId = await config.deviceIdProvider();
      final response = await refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
        options: Options(
          headers: {
            'X-App-Version': config.appVersion,
            'X-Device-Id': deviceId,
          },
        ),
      );
      final data = response.data;
      final newAccess = data?['access_token'] as String?;
      final newRefresh = data?['refresh_token'] as String?;
      if (newAccess == null ||
          newAccess.isEmpty ||
          newRefresh == null ||
          newRefresh.isEmpty) {
        return null;
      }
      final pair = TokenPair(accessToken: newAccess, refreshToken: newRefresh);
      await tokenStore.saveTokens(pair);
      return pair;
    } on DioException catch (e) {
      if (ApiException.fromDioException(e).code == 'DEVICE_REVOKED') {
        await onDeviceRevoked?.call();
      }
      return null;
    }
  }

  Future<void> _retryRequest(
    RequestOptions requestOptions,
    String newAccessToken,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      final retryHeaders = Map<String, dynamic>.from(requestOptions.headers)
        ..['Authorization'] = 'Bearer $newAccessToken';
      final retryExtra = Map<String, dynamic>.from(requestOptions.extra)
        ..[_retriedKey] = true;
      final response = await dio.fetch<dynamic>(
        requestOptions.copyWith(headers: retryHeaders, extra: retryExtra),
      );
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
