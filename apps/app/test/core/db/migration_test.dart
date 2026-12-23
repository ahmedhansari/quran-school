import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/db/app_database.dart';

void main() {
  test('upgrading a version 1 database adds the offline tables and keeps its data', () async {
    final dir = await Directory.systemTemp.createTemp('qs_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.db');

    // A version 1 database as shipped before the offline tables.
    final old = AppDatabase(NativeDatabase(file));
    await old.setMetaValue('kept', 'yes');
    for (final table in ['students', 'enrollments', 'plans', 'recitation_events', 'attendance_events', 'feature_flags', 'outbox', 'sync_state', 'halaqat']) {
      await old.customStatement('DROP TABLE $table');
    }
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await upgraded.getMetaValue('kept'), 'yes');
    expect(await upgraded.pendingCount(), 0);
    expect(await upgraded.select(upgraded.students).get(), isEmpty);
    await upgraded.setSyncValue('cursor', 'c');
    expect(await upgraded.select(upgraded.halaqat).get(), isEmpty);
  });

  test('upgrading version 2 adds the halaqat table and keeps unsent records', () async {
    final dir = await Directory.systemTemp.createTemp('qs_migration2');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.db');
    final old = AppDatabase(NativeDatabase(file));
    await old.setSyncValue('school_id', 'kept');
    await old.setSyncValue('cursor', 'old');
    await old.customStatement('DROP TABLE halaqat');
    await old.customStatement('PRAGMA user_version = 2');
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await upgraded.syncValue('school_id'), 'kept');
    expect(await upgraded.syncValue('cursor'), isNull, reason: 'pull again so halaqa names arrive');
    expect(await upgraded.select(upgraded.halaqat).get(), isEmpty);
  });
}
