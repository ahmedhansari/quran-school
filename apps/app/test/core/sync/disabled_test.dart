import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/sync/sync_api.dart';

void main() {
  test('a school without the daily record is told apart from a failing server', () async {
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(DioException.badResponse(
              statusCode: 403,
              requestOptions: options,
              response: Response(requestOptions: options, statusCode: 403, data: {'error': {'code': 'FEATURE_DISABLED'}})))));
    await expectLater(HttpSyncApi(dio).pull(halaqaIds: const [], deviceId: 'd'), throwsA(isA<SyncDisabledException>()));
  });
}
