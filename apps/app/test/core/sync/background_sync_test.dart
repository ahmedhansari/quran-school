import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/api/token_store.dart';
import 'package:quran_school_app/core/sync/background_sync.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';

import '../../features/teacher/seed.dart';
import 'fake_server.dart';

void main() {
  test(
    'T215: with the app closed, records waiting on the device are sent once',
    () async {
      final db = memoryDb();
      addTearDown(db.close);
      await seed(db);
      final server = FakeServer();
      Future<dynamic> run() => runBackgroundSync(
        db: db,
        tokens: MemoryTokenStore(),
        baseUrl: 'http://unused',
        appVersion: '1.0.0',
        api: server,
      );

      expect(
        await run(),
        isNull,
        reason: 'no school stored yet: nothing to do',
      );

      await db.setSyncValue('school_id', 'school-1');
      expect(await run(), isNull, reason: 'nothing waiting');
      expect(server.pushCalls, 0);

      final recorder = EventRecorder(db);
      for (final student in ['s-1', 's-2']) {
        await recorder.recitation(
          studentId: student,
          halaqaId: 'h-1',
          type: 'new',
          from: const (2, 1),
          to: const (2, 5),
          grade: 4,
          editionId: 'ed-1',
        );
      }
      final report = await run();
      expect(report?.error, isNull);
      expect(report?.sent, 2);
      expect(server.stored, hasLength(2));
      expect(await db.pendingCount(), 0);
    },
  );

  test(
    'T215: no connection in the background keeps everything for the next run',
    () async {
      final db = memoryDb();
      addTearDown(db.close);
      await seed(db);
      await db.setSyncValue('school_id', 'school-1');
      await EventRecorder(db).recitation(
        studentId: 's-1',
        halaqaId: 'h-1',
        type: 'new',
        from: const (2, 1),
        to: const (2, 5),
        grade: 4,
        editionId: 'ed-1',
      );
      final server = FakeServer()..failBefore = (_) => true;
      final report = await runBackgroundSync(
        db: db,
        tokens: MemoryTokenStore(),
        baseUrl: 'http://unused',
        appVersion: '1.0.0',
        api: server,
      );
      expect(report?.error, isNotNull);
      expect(await db.pendingCount(), 1);
    },
  );
}
