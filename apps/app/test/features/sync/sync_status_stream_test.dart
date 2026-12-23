import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';

void main() {
  test('the status follows the outbox', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(overrides: [localDatabaseProvider.overrideWith((ref) => db)]);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    final seen = <int>[];
    container.listen(syncStatusProvider, (_, next) {
      if (next.value != null) seen.add(next.value!.pending);
    }, fireImmediately: true);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await EventRecorder(db).attendance(studentId: 's', halaqaId: 'h', sessionDate: '2026-12-22', status: 'present');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(seen.first, 0);
    expect(seen.last, 1);
  });
}
