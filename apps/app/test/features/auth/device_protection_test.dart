import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/auth/session_controller.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/features/auth/idle_sign_out.dart';

import 'fake_auth.dart';

class _Server implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async => ResponseBody.fromString(
        jsonEncode({'error': {'code': 'DEVICE_REVOKED', 'message': 'withdrawn'}}),
        401,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
}

void main() {
  late Device device;
  setUp(() => device = Device());
  tearDown(() => device.db.close());

  test('a withdrawn device is noticed on refresh', () async {
    var revoked = 0;
    final refresh = Dio()..httpClientAdapter = _Server();
    final dio = createApiDio(
      config: ApiConfig(baseUrl: 'http://x', appVersion: '1.0.0', deviceIdProvider: () async => 'd'),
      tokenStore: MemoryTokenStore(initialTokens: const TokenPair(accessToken: 'a', refreshToken: 'r')),
      refreshDio: refresh,
      onUpdateRequired: (_) {},
      onSessionExpired: () async {},
      onDeviceRevoked: () async => revoked++,
    )..httpClientAdapter = _Server();
    await expectLater(dio.get<Object?>('/sync/pull'), throwsA(isA<DioException>()));
    expect(revoked, 1);
  });

  test('withdrawal wipes the records, the roster and the saved numbers', () async {
    final db = device.db;
    await db.into(db.students).insert(StudentsCompanion.insert(id: 's', globalStudentId: 'g', fullName: 'سالم', gender: 'm', status: 'active'));
    await db.into(db.outbox).insert(OutboxCompanion.insert(entityType: 'attendance', entityId: 'e', payload: '{}', createdAtMs: 1));
    await db.setMetaValue('dashboard:school-1:7d:', '{"struggling":[{"name":"سالم"}]}');
    final id = await db.deviceId();
    final container = device.container();
    addTearDown(container.dispose);
    await container.read(sessionProvider.notifier).restored;

    await container.read(sessionProvider.notifier).deviceRevoked();

    expect(await db.select(db.students).get(), isEmpty);
    expect(await db.pendingCount(), 0);
    expect(await db.getMetaValue('dashboard:school-1:7d:'), isNull);
    expect(await db.deviceId(), id);
    expect(container.read(sessionProvider), isA<SignedOut>());
  });

  testWidgets('after 15 idle minutes on Windows or web the password is asked again; a touch restarts the count', (tester) async {
    var expired = 0;
    var now = DateTime(2026, 12, 23, 8);
    Widget app({required bool enabled}) => MaterialApp(
          home: IdleSignOut(
            enabled: enabled,
            clock: () => now,
            onIdle: () => expired++,
            child: const Scaffold(body: Center(child: Text('x'))),
          ),
        );
    Future<void> pass(int minutes) async {
      for (var i = 0; i < minutes * 2; i++) {
        now = now.add(const Duration(seconds: 30));
        await tester.pump(const Duration(seconds: 30));
      }
    }

    await tester.pumpWidget(app(enabled: true));
    await pass(14);
    await tester.tap(find.text('x'));
    await pass(14);
    expect(expired, 0);
    await pass(2);
    expect(expired, 1);

    await tester.pumpWidget(app(enabled: false));
    await pass(20);
    expect(expired, 1);
  });
}
