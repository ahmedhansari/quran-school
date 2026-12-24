import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/api/token_store.dart';
import 'package:quran_school_app/core/sync/background_task.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';

import '../../features/teacher/seed.dart';
import 'fake_server.dart';

void main() {
  test('T215: the periodic task has a unique name and a 15 minute period', () {
    expect(backgroundSyncTaskName, isNotEmpty);
    expect(backgroundSyncFrequency, const Duration(minutes: 15));
  });

  test('T215: the task opens the database, sends waiting records, then closes it', () async {
    final db = memoryDb();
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
    final server = FakeServer();
    var opened = 0;
    final ok = await runBackgroundSyncTask(
      openDb: () async {
        opened++;
        return db;
      },
      tokens: MemoryTokenStore(),
      baseUrl: 'http://unused',
      appVersion: '1.0.0',
      api: server,
    );
    expect(ok, isTrue);
    expect(opened, 1);
    expect(server.stored, hasLength(1));
    // The task closed it: using it again must fail.
    await expectLater(db.pendingCount(), throwsA(anything));
  });

  test('T215: a task that cannot open the database reports failure so WorkManager retries', () async {
    final ok = await runBackgroundSyncTask(
      openDb: () async => throw StateError('no key'),
      tokens: MemoryTokenStore(),
      baseUrl: 'http://unused',
      appVersion: '1.0.0',
    );
    expect(ok, isFalse);
  });
}
