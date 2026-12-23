import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../auth/session_controller.dart';
import '../db/database_providers.dart';

import 'api_config.dart';
import 'app_version_interceptor.dart';
import 'auth_interceptor.dart';
import 'token_store.dart';
import 'update_required_state.dart';

export 'api_config.dart';
export 'api_error.dart';
export 'app_version_interceptor.dart';
export 'auth_interceptor.dart';
export 'token_store.dart';
export 'update_required_state.dart';

/// Builds a configured [Dio] client with required headers, single-flight
/// refresh rotation, and HTTP `426` update detection.
Dio createApiDio({
  required ApiConfig config,
  required TokenStore tokenStore,
  required void Function(UpdateRequiredState state) onUpdateRequired,
  required Future<void> Function() onSessionExpired,
  Future<void> Function()? onDeviceRevoked,
  Dio? refreshDio,
}) {
  final options = BaseOptions(
    baseUrl: config.baseUrl,
    connectTimeout: config.connectTimeout,
    receiveTimeout: config.receiveTimeout,
    sendTimeout: config.sendTimeout,
  );
  final dio = Dio(options);
  final effectiveRefreshDio = refreshDio ?? Dio(options);

  dio.interceptors.addAll([
    AuthInterceptor(
      config: config,
      tokenStore: tokenStore,
      dio: dio,
      refreshDio: effectiveRefreshDio,
      onSessionExpired: onSessionExpired,
      onDeviceRevoked: onDeviceRevoked,
    ),
    AppVersionInterceptor(onUpdateRequired: onUpdateRequired),
  ]);

  return dio;
}

const _defaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:3000/api/v1',
);
const _defaultAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.0.0',
);

final _ephemeralDeviceIdProvider = Provider<String>((ref) => const Uuid().v4());

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => createDefaultTokenStore(),
);

/// The school of the signed-in, unlocked session.
final activeSchoolIdProvider = Provider<String?>((ref) {
  final session = ref.watch(sessionProvider);
  return session is Ready ? session.membership?.schoolId : null;
});

final apiConfigProvider = Provider<ApiConfig>((ref) {
  return ApiConfig(
    baseUrl: _defaultApiBaseUrl,
    appVersion: _defaultAppVersion,
    deviceIdProvider: () async {
      // Persisted with the local database; web has none and stays per launch.
      final db = await ref.read(localDatabaseProvider.future);
      return await db?.deviceId() ?? ref.read(_ephemeralDeviceIdProvider);
    },
    schoolIdProvider: () async => ref.read(activeSchoolIdProvider),
  );
});

final apiClientProvider = Provider<Dio>((ref) {
  final config = ref.watch(apiConfigProvider);
  final tokenStore = ref.watch(tokenStoreProvider);
  return createApiDio(
    config: config,
    tokenStore: tokenStore,
    onUpdateRequired: (state) {
      ref.read(appUpdateRequiredProvider.notifier).requireUpdate(state);
    },
    onSessionExpired: () => ref.read(sessionProvider.notifier).expire(),
    onDeviceRevoked: () => ref.read(sessionProvider.notifier).deviceRevoked(),
  );
});
