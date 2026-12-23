// End-to-end check of the offline foundation against a running server.
// Skipped unless E2E_API_URL is set. The school, its admin and its teacher must
// already exist, with the `daily_record_v1` feature switched on; see the E2E_* variables below.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/auth/auth_api.dart';
import 'package:quran_school_app/core/auth/secure_values.dart';
import 'package:quran_school_app/core/auth/session_controller.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/progress/next_range.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';
import 'package:quran_school_app/core/sync/sync_api.dart';
import 'package:quran_school_app/core/sync/sync_engine.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';

final env = Platform.environment;

Future<Dio> signedIn(String base, String phone, String school, String device) async {
  final dio = Dio(BaseOptions(baseUrl: base, headers: {'X-App-Version': '1.0.0', 'X-Device-Id': device}));
  final login = await dio.post<Map<String, Object?>>('/auth/login', data: {'phone': phone, 'password': env['E2E_PASSWORD']});
  dio.options.headers['Authorization'] = 'Bearer ${login.data!['access_token']}';
  dio.options.headers['X-School-Id'] = school;
  return dio;
}

void main() {
  final base = env['E2E_API_URL'];

  test('offline recording reaches the real server once, and comes back on another device', () async {
    final school = env['E2E_SCHOOL']!;
    final edition = env['E2E_EDITION']!;
    final db = AppDatabase(NativeDatabase.memory());
    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    addTearDown(db2.close);

    final admin = await signedIn(base!, env['E2E_ADMIN_PHONE']!, school, 'e2e-admin');
    Future<String> create(String path, Map<String, Object?> body) async =>
        (await admin.post<Map<String, Object?>>(path, data: body)).data!['id'] as String;
    final halaqa = await create('/halaqat', {'name': 'حلقة التجربة'});
    await admin.post<Object?>('/halaqat/$halaqa/teachers', data: {'user_id': env['E2E_TEACHER_ID']});
    final students = <String>[];
    for (final name in ['أحمد', 'سالم', 'يوسف']) {
      final id = await create('/students', {'full_name': name, 'gender': 'm'});
      await admin.post<Object?>('/halaqat/$halaqa/enrollments', data: {'student_id': id});
      students.add(id);
    }

    final deviceId = await db.deviceId();
    final teacher = await signedIn(base, env['E2E_TEACHER_PHONE']!, school, deviceId);
    SyncEngine engine(AppDatabase database, SyncApi api) =>
        SyncEngine(db: database, api: api, schoolId: school, appVersion: '1.0.0');
    final online = engine(db, HttpSyncApi(teacher));

    // First sync brings the roster.
    final first = await online.sync();
    expect(first.error, isNull);
    expect((await db.select(db.students).get()).map((s) => s.fullName).toSet(), {'أحمد', 'سالم', 'يوسف'});

    // The connection drops: records are kept on the device.
    final recorder = EventRecorder(db);
    final offline = engine(db, HttpSyncApi(Dio(BaseOptions(baseUrl: 'http://127.0.0.1:9'))));
    final recited = <String>[];
    for (var i = 0; i < 1201; i++) {
      recited.add(await recorder.recitation(
        studentId: students[i % 3], halaqaId: halaqa, type: 'new', from: const (2, 1), to: const (2, 5),
        grade: 1 + i % 5, editionId: edition, errorTags: const ['tajweed'], note: 'ملاحظة',
      ));
    }
    final correction = await recorder.recitation(
      studentId: students[0], halaqaId: halaqa, type: 'correction', correctsEventId: recited.first,
      from: const (2, 1), to: const (2, 5), grade: 5, editionId: edition,
    );
    await recorder.attendance(studentId: students[1], halaqaId: halaqa, sessionDate: '2026-12-20', status: 'late');
    // One record the server must refuse (a student who is not in this halaqa).
    final stranger = await create('/students', {'full_name': 'غير مسجل', 'gender': 'm'});
    final refused = await recorder.attendance(studentId: stranger, halaqaId: halaqa, sessionDate: '2026-12-20', status: 'present');

    expect((await offline.sync()).error, SyncError.offline);
    expect(await db.pendingCount(), 1204);

    // The connection returns.
    final sent = await online.sync();
    expect(sent.error, isNull);
    expect((sent.sent, sent.rejected), (1203, 1));
    final left = (await db.select(db.outbox).get()).single;
    expect((left.entityId, left.lastError), (refused, 'STUDENT_NOT_IN_HALAQA'));

    // A reply that was lost: sending the same records again creates nothing new.
    final events = await db.select(db.recitationEvents).get();
    expect(events, hasLength(1202));
    final again = await HttpSyncApi(teacher).push(deviceId: deviceId, appVersion: '1.0.0', events: [
      {
        'entity': 'recitation', 'schema_version': 1,
        'data': {
          'id': correction, 'student_id': students[0], 'halaqa_id': halaqa, 'type': 'correction', 'corrects_event_id': recited.first,
          'mushaf_edition_id': edition, 'from_surah': 2, 'from_ayah': 1, 'to_surah': 2, 'to_ayah': 5, 'grade': 5,
          'recorded_at': events.firstWhere((e) => e.id == correction).recordedAt,
        },
      }
    ]);
    expect(again.single.status, PushStatus.duplicate);

    // A second device of the same teacher receives the whole history, paged.
    final other = await signedIn(base, env['E2E_TEACHER_PHONE']!, school, await db2.deviceId());
    final pulled = await engine(db2, HttpSyncApi(other)).sync();
    expect(pulled.error, isNull);
    expect((await db2.select(db2.recitationEvents).get()).map((e) => e.id).toSet(), {...recited, correction});
    expect(await db2.select(db2.attendanceEvents).get(), hasLength(1));

    // The halaqa is taken away from the teacher: its data leaves the device, unsent work stays.
    final psql = await Process.run('psql', [
      env['E2E_DATABASE_URL']!, '-v', 'ON_ERROR_STOP=1', '-c', "DELETE FROM halaqa_teachers WHERE halaqa_id = '$halaqa'",
    ]);
    expect(psql.exitCode, 0, reason: '${psql.stderr}');
    expect((await engine(db2, HttpSyncApi(other)).sync()).error, isNull);
    expect(await db2.select(db2.students).get(), isEmpty);
    expect(await db2.select(db2.recitationEvents).get(), isEmpty);
    expect((await online.sync()).error, isNull);
    expect(await db.select(db.recitationEvents).get(), isEmpty);
    expect(await db.pendingCount(), 1);
  }, skip: base == null ? 'needs a running server (E2E_API_URL)' : null, timeout: const Timeout(Duration(minutes: 5)));

  test('setup code, sign in, sync, guardian link and sign out through the app itself', () async {
    final school = env['E2E_SCHOOL']!;
    final admin = await signedIn(base!, env['E2E_ADMIN_PHONE']!, school, 'e2e-admin-2');
    final phone = env['E2E_TEACHER_PHONE']!;
    const password = 'new-teacher-password-7';
    final code = (await admin.post<Map<String, Object?>>('/members/${env['E2E_TEACHER_ID']}/setup-code')).data!['code'] as String;

    ProviderContainer install() {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(overrides: [
        localDatabaseProvider.overrideWith((ref) => db),
        secureValuesProvider.overrideWithValue(MemorySecureValues()),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
        apiConfigProvider.overrideWith((ref) => ApiConfig(
              baseUrl: base,
              appVersion: '1.0.0',
              deviceIdProvider: db.deviceId,
              schoolIdProvider: () async => ref.read(activeSchoolIdProvider),
            )),
      ]);
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
      return container;
    }

    final device = install();
    final session = device.read(sessionProvider.notifier);
    await session.restored;
    await session.activate(code: code, phone: phone, password: password);
    await session.setPin('1234');
    expect(device.read(sessionProvider), isA<Ready>());
    expect(device.read(activeSchoolIdProvider), school);
    final engine = await device.read(syncEngineProvider.future);
    expect((await engine!.sync()).error, isNull);
    expect(await session.signOut(), 0);
    expect(device.read(sessionProvider), isA<SignedOut>());

    Matcher fails(AuthError error) => throwsA(isA<AuthFailure>().having((f) => f.error, 'error', error));
    await expectLater(session.activate(code: code, phone: phone, password: password), fails(AuthError.invalidCode));
    await session.signIn(phone, password);
    await session.signOut();

    // A guardian redeems the school's link code.
    final student = (await admin.post<Map<String, Object?>>('/students', data: {'full_name': 'ابن التجربة', 'gender': 'm'})).data!['id'];
    final guardianPhone = '09${DateTime.now().millisecondsSinceEpoch % 100000000}';
    final link = (await admin.post<Map<String, Object?>>('/link-codes', data: {'guardian_phone': guardianPhone, 'student_ids': [student]})).data!['code'] as String;
    await session.linkGuardian(code: link, phone: guardianPhone, password: password, displayName: 'ولي التجربة');
    final guardian = device.read(sessionProvider) as NeedsPin;
    expect(guardian.membership!.role, 'guardian');
    expect(await device.read(syncEngineProvider.future), isNull);
    await session.signOut();

    for (var i = 0; i < 5; i++) {
      await expectLater(session.signIn(phone, 'wrong-password'), fails(AuthError.invalidCredentials));
    }
    await expectLater(session.signIn(phone, password), fails(AuthError.throttled));
  }, skip: base == null ? 'needs a running server (E2E_API_URL)' : null);

  test('plan, mushaf download and suggestion work end to end', () async {
    final school = env['E2E_SCHOOL']!;
    final admin = await signedIn(base!, env['E2E_ADMIN_PHONE']!, school, 'e2e-admin-3');
    Future<String> create(String path, Map<String, Object?> body) async =>
        (await admin.post<Map<String, Object?>>(path, data: body)).data!['id'] as String;
    final halaqa = await create('/halaqat', {'name': 'حلقة الخطة'});
    await admin.post<Object?>('/halaqat/$halaqa/teachers', data: {'user_id': env['E2E_TEACHER_ID']});
    final student = await create('/students', {'full_name': 'طالب الخطة', 'gender': 'm'});
    await admin.post<Object?>('/halaqat/$halaqa/enrollments', data: {'student_id': student});

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    // The first test above changes the teacher's password, so sign in with whichever is current.
    Dio teacher;
    try {
      teacher = await signedIn(base, env['E2E_TEACHER_PHONE']!, school, await db.deviceId());
    } on DioException {
      teacher = await signedIn(base, env['E2E_ADMIN_PHONE']!, school, await db.deviceId());
    }
    await teacher.put<Object?>('/students/$student/plan', data: {
      'direction': 'backward', 'start_surah': 114, 'start_ayah': 1, 'daily_new_ayahs': 3, 'minor_review_pages': 2, 'major_review_juz': 0.5,
    });
    final engine = SyncEngine(db: db, api: HttpSyncApi(teacher), schoolId: school, appVersion: '1.0.0');
    expect((await engine.sync()).error, isNull);
    expect((await db.select(db.halaqat).get()).map((h) => h.name), contains('حلقة الخطة'));
    final mushaf = MushafData.fromBundle((jsonDecode((await db.syncValue('mushaf_bundle'))!) as Map).cast());
    expect(mushaf.ayahs.length, 6214);
    final plan = await (db.select(db.plans)..where((p) => p.studentId.equals(student))).getSingle();
    final next = suggestNextRange(
      mushaf,
      PlanRules(backward: plan.direction == 'backward', start: (plan.startSurah, plan.startAyah), dailyNewAyahs: plan.dailyNewAyahs!.toInt()),
      const [],
      'new',
    )!;
    expect(next, (from: (114, 1), to: (114, 3)));
    await EventRecorder(db).recitation(
      studentId: student, halaqaId: halaqa, type: 'new', from: next.from, to: next.to, grade: 5, editionId: (await db.syncValue('mushaf_edition_id'))!,
    );
    final sent = await engine.sync();
    expect((sent.error, sent.sent, sent.rejected), (null, 1, 0));

    // The roll call, and the teacher's major review of one hizb and a half.
    await EventRecorder(db).attendance(studentId: student, halaqaId: halaqa, sessionDate: '2026-12-23', status: 'absent');
    expect((await engine.sync()).sent, 1);
    final day = (await admin.get<Map<String, Object?>>('/halaqat/$halaqa/attendance', queryParameters: {'date': '2026-12-23'})).data!;
    expect((day['records'] as List).single, containsPair('status', 'absent'));
    expect(day['rate'], 0);
    await teacher.put<Object?>('/students/$student/plan', data: {
      'direction': 'backward', 'start_surah': 114, 'start_ayah': 1, 'daily_new_ayahs': 3, 'minor_review_pages': 2, 'major_review_juz': 0, 'major_review_thumns': 12,
    });
    expect((await engine.sync()).error, isNull);
    expect((await (db.select(db.plans)..where((p) => p.studentId.equals(student))).getSingle()).majorReviewThumns, 12);
  }, skip: base == null ? 'needs a running server (E2E_API_URL)' : null);
}
