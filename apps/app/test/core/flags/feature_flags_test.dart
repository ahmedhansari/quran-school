import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/flags/feature_flags.dart';

import '../../features/teacher/seed.dart';

Dio fake(Map<String, Object?>? body) => Dio()
  ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
    if (body == null) return h.reject(DioException(requestOptions: o, type: DioExceptionType.connectionError));
    expect(o.path, '/me/features');
    h.resolve(Response(requestOptions: o, statusCode: 200, data: body));
  }));

void main() {
  late AppDatabase db;
  setUp(() => db = memoryDb());
  tearDown(() => db.close());

  Future<Map<String, bool>> flags(Dio api, {String school = 's1'}) async {
    final container = ProviderContainer(overrides: [
      localDatabaseProvider.overrideWith((ref) => db),
      apiClientProvider.overrideWithValue(api),
      activeSchoolIdProvider.overrideWithValue(school),
    ]);
    addTearDown(container.dispose);
    return container.read(featureFlagsProvider.future);
  }

  test('T082: reads the active school\'s flags from /me/features', () async {
    final f = await flags(fake({'s1': {'daily_record_v1': true, 'guardian_portal': false}, 's2': {'guardian_portal': true}}));
    expect(f, {'daily_record_v1': true, 'guardian_portal': false});
  });

  test('T082: offline, the last known flags are used; a feature never seen is off', () async {
    await flags(fake({'s1': {'daily_record_v1': true}}));
    final f = await flags(fake(null));
    expect(f['daily_record_v1'], isTrue);
    expect(f['guardian_portal'], isNull);
  });

  test('T082: no flags known at all means everything is off', () async {
    expect(await flags(fake(null)), isEmpty);
  });
}
