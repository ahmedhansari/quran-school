import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';
import 'package:quran_school_app/core/sync/sync_engine.dart';

import 'fake_server.dart';

void main() {
  test('T216: 10,000 events over a bad connection arrive once each, none lost (SC-012)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final server = FakeServer()
      ..failBefore = flaky(1, 0.35)
      ..failAfter = flaky(2, 0.25);
    final recorder = EventRecorder(db);
    final engine = SyncEngine(db: db, api: server, schoolId: 'school-1', appVersion: '1.0.0');
    final recorded = <String>{};
    var rounds = 0;
    var failures = 0;
    // Recording goes on while the connection comes and goes.
    while (recorded.length < 10000) {
      await db.transaction(() async {
        for (var i = 0; i < 250 && recorded.length < 10000; i++) {
          recorded.add(await recorder.attendance(studentId: 'st-$i', halaqaId: 'h-1', sessionDate: '2026-12-22', status: 'present'));
        }
      });
      if ((await engine.sync()).error != null) failures++;
    }
    while (await db.pendingCount() > 0 && rounds++ < 500) {
      if ((await engine.sync()).error != null) failures++;
    }
    expect(await db.pendingCount(), 0);
    expect(server.stored.length, 10000);
    expect(server.stored.keys.toSet(), recorded);
    expect(failures, greaterThan(5), reason: 'the connection really was cut');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
