import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';

typedef Json = Map<String, Object?>;

/// The guardian reads from the server only: nothing about students is kept on their phone.
Future<Json> _get(Ref ref, String path) async {
  final res = await ref.watch(apiClientProvider).get<Object?>(path);
  return (res.data as Map).cast<String, Object?>();
}

List<Json> rowsOf(Object? value) => [for (final v in (value as List? ?? const [])) (v as Map).cast<String, Object?>()];

/// Failures are shown with a retry button, so the provider does not retry on its own.
Duration? _noRetry(int count, Object error) => null;

final childrenProvider = FutureProvider.autoDispose<List<Json>>(
    (ref) async => rowsOf((await _get(ref, '/guardian/children'))['items']),
    retry: _noRetry);

final timelineProvider = FutureProvider.autoDispose.family<List<Json>, String>(
    (ref, id) async => rowsOf((await _get(ref, '/guardian/children/$id/timeline'))['days']),
    retry: _noRetry);

final childProgressProvider = FutureProvider.autoDispose.family<Json, String>(
    (ref, id) => _get(ref, '/guardian/children/$id/progress'),
    retry: _noRetry);

final notificationsProvider = FutureProvider.autoDispose<List<Json>>(
    (ref) async => rowsOf((await _get(ref, '/guardian/notifications'))['items']),
    retry: _noRetry);

final frequencyProvider = FutureProvider.autoDispose<String>(
    (ref) async => (await _get(ref, '/guardian/notification-prefs'))['frequency'] as String? ?? 'daily',
    retry: _noRetry);

/// The server's error code, when it answered with one.
String? errorCodeOf(Object error) => error is DioException ? ApiException.fromDioException(error).code : null;
