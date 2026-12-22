import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';
import 'package:quran_school_app/core/sync/sync_engine.dart';

import 'fake_server.dart';

void main() {
  late AppDatabase db;
  late FakeServer server;
  late EventRecorder recorder;
  var now = DateTime.utc(2026, 12, 22, 8);

  SyncEngine engine({String school = 'school-1'}) =>
      SyncEngine(db: db, api: server, schoolId: school, appVersion: '1.0.0', clock: () => now);

  Future<String> recite({int grade = 4, String type = 'new', String? corrects}) => recorder.recitation(
        studentId: 'st-1',
        halaqaId: 'h-1',
        type: type,
        from: const (2, 1),
        to: const (2, 5),
        grade: grade,
        editionId: 'ed-1',
        correctsEventId: corrects,
      );

  setUp(() {
    now = DateTime.utc(2026, 12, 22, 8);
    db = AppDatabase(NativeDatabase.memory());
    server = FakeServer();
    recorder = EventRecorder(db, clock: () => now);
  });
  tearDown(() => db.close());

  group('saving', () {
    test('stores the event and its outbox entry together, with a UUIDv7', () async {
      final id = await recite();
      expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect((await db.select(db.recitationEvents).get()).single.id, id);
      final queued = (await db.select(db.outbox).get()).single;
      expect(queued.entityId, id);
      expect(queued.entityType, 'recitation');
    });

    test('rejects what the server would reject for shape', () async {
      await expectLater(recite(grade: 6), throwsArgumentError);
      await expectLater(recite(type: 'correction'), throwsArgumentError);
      expect(await db.select(db.outbox).get(), isEmpty);
      expect(await db.select(db.recitationEvents).get(), isEmpty);
    });

    test('sends the fields the server expects', () async {
      final id = await recite();
      await recorder.attendance(studentId: 'st-1', halaqaId: 'h-1', sessionDate: '2026-12-22', status: 'late', sessionSlot: 2);
      await engine().sync();
      final recitation = server.stored[id]!;
      expect(recitation['entity'], 'recitation');
      expect(recitation['schema_version'], 1);
      expect(recitation['data'], {
        'id': id,
        'student_id': 'st-1',
        'halaqa_id': 'h-1',
        'type': 'new',
        'corrects_event_id': null,
        'mushaf_edition_id': 'ed-1',
        'session_slot': null,
        'from_surah': 2,
        'from_ayah': 1,
        'to_surah': 2,
        'to_ayah': 5,
        'grade': 4,
        'error_tags': <String>[],
        'note': null,
        'recorded_at': '2026-12-22T08:00:00.000Z',
      });
      final attendance = server.stored.values.last['data'] as Map;
      expect(attendance['session_date'], '2026-12-22');
      expect(attendance['session_slot'], 2);
      expect(attendance['status'], 'late');
    });
  });

  group('sending', () {
    test('removes only confirmed events and keeps rejected ones with the reason', () async {
      final ok = await recite();
      final bad = await recite();
      server.rejectIds.add(bad);
      final report = await engine().sync();
      expect((report.sent, report.rejected, report.error), (1, 1, null));
      final left = (await db.select(db.outbox).get()).single;
      expect(left.entityId, bad);
      expect(left.lastError, 'NOT_YOUR_HALAQA');
      expect(left.attempts, 1);
      expect(server.stored.keys, [ok]);
      // The local copy of the history is untouched either way (append-only).
      expect(await db.select(db.recitationEvents).get(), hasLength(2));
    });

    test('a duplicate counts as confirmed', () async {
      await recite();
      server.failAfter = (call) => call == 1;
      expect((await engine().sync()).error, isNotNull);
      expect(await db.pendingCount(), 1);
      final report = await engine().sync();
      expect((report.sent, report.error), (1, null));
      expect(await db.pendingCount(), 0);
      expect(server.stored, hasLength(1));
    });

    test('carries on after a cut in the middle, in the order recorded', () async {
      final ids = <String>[for (var i = 0; i < 1200; i++) await recite()];
      server.failBefore = (call) => call == 2;
      final first = await engine().sync();
      expect((first.sent, first.error != null), (500, true));
      expect(await db.pendingCount(), 700);
      await engine().sync();
      expect(await db.pendingCount(), 0);
      expect(server.batchSizes, [500, 500, 200]);
      expect(server.stored.keys.toList(), ids);
    });

    test('does not run twice at the same time', () async {
      await recite();
      final e = engine();
      await Future.wait([e.sync(), e.sync()]);
      expect(server.pushCalls, 1);
    });

    test('counts events waiting more than 24 hours', () async {
      await recite();
      expect(await db.staleCount(now.add(const Duration(hours: 23))), 0);
      expect(await db.staleCount(now.add(const Duration(hours: 25))), 1);
    });

    test('remembers when the last complete sync happened, and a stable device id', () async {
      final device = await db.deviceId();
      expect(await db.lastSyncAt(), isNull);
      await engine().sync();
      expect(await db.lastSyncAt(), now);
      expect(await db.deviceId(), device);
    });
  });
}
