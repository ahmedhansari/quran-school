// End-to-end check of the offline foundation against a running server.
// Skipped unless E2E_API_URL is set. The school, its admin and its teacher must
// already exist; see the E2E_* variables below.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';
import 'package:quran_school_app/core/sync/sync_api.dart';
import 'package:quran_school_app/core/sync/sync_engine.dart';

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
}
