import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'database_key_store.dart';
import 'db_executor_stub.dart'
    if (dart.library.io) 'db_executor_native.dart';
import 'sync_tables.dart';

part 'app_database.g.dart';

/// Raised if local database access is attempted on web (`kIsWeb`).
class LocalStorageDisabledOnWebException implements Exception {
  const LocalStorageDisabledOnWebException();

  @override
  String toString() =>
      'LocalStorageDisabledOnWebException: Local SQLCipher storage is disabled on web.';
}

/// Minimal foundation key-value metadata table stored inside the encrypted DB.
class LocalMetaEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Validates [key] and emits SQLCipher `PRAGMA key` with single-quote escaping.
void buildSqlCipherSetup(
  String key, {
  required void Function(String sql) execute,
}) {
  if (key.trim().isEmpty) {
    throw ArgumentError.value(key, 'key', 'Encryption key must not be empty');
  }
  final escaped = key.replaceAll("'", "''");
  execute("PRAGMA key = '$escaped';");
}

/// Sign-out was asked while records are still waiting to be sent.
class PendingEventsException implements Exception {
  const PendingEventsException(this.count);
  final int count;

  @override
  String toString() => 'PendingEventsException: $count unsent records.';
}

@DriftDatabase(tables: [
  LocalMetaEntries,
  Halaqat,
  Students,
  Enrollments,
  Plans,
  RecitationEvents,
  AttendanceEvents,
  FeatureFlags,
  Outbox,
  SyncStateEntries,
  PendingExamResults,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 5;

  /// Additive only: 2 added the offline tables, 3 added halaqa names,
  /// 4 their schedules, 5 the exam results waiting to be sent.
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            for (final table in _offlineTables) {
              await m.createTable(table);
            }
          } else if (from < 3) {
            await m.createTable(halaqat);
          } else if (from < 4) {
            await m.addColumn(halaqat, halaqat.schedule);
          }
          if (from < 5) {
            await m.createTable(pendingExamResults);
          }
          if (from >= 2 && from < 3) {
            // Start the next pull from the beginning so names arrive.
            await (delete(syncStateEntries)..where((t) => t.key.equals('cursor'))).go();
          }
        },
      );

  List<TableInfo<Table, Object?>> get _offlineTables => [
        halaqat,
        students,
        enrollments,
        plans,
        recitationEvents,
        attendanceEvents,
        featureFlags,
        outbox,
        syncStateEntries,
      ];

  Future<String?> syncValue(String key) async =>
      (await (select(syncStateEntries)..where((t) => t.key.equals(key)))
              .getSingleOrNull())
          ?.value;

  Future<void> setSyncValue(String key, String? value) async {
    if (value == null) {
      await (delete(syncStateEntries)..where((t) => t.key.equals(key))).go();
    } else {
      await into(syncStateEntries).insertOnConflictUpdate(
        SyncStateEntriesCompanion.insert(key: key, value: value),
      );
    }
  }

  /// Stable for the life of the installation; the server ties sessions to it.
  Future<String> deviceId() => transaction(() async {
        final existing = await getMetaValue('device_id');
        if (existing != null) return existing;
        final created = const Uuid().v4();
        await setMetaValue('device_id', created);
        return created;
      });

  Future<int> pendingCount() => _countOutbox();

  /// Records waiting longer than 24 hours.
  Future<int> staleCount(DateTime now) => _countOutbox(
        before: now.subtract(const Duration(hours: 24)).millisecondsSinceEpoch,
      );

  Future<int> _countOutbox({int? before}) async {
    final count = outbox.seq.count();
    final query = selectOnly(outbox)..addColumns([count]);
    if (before != null) {
      query.where(outbox.createdAtMs.isSmallerThanValue(before));
    }
    return (await query.getSingle()).read(count)!;
  }

  Future<DateTime?> lastSyncAt() async {
    final value = await syncValue('last_sync_at');
    return value == null ? null : DateTime.parse(value);
  }

  /// Removes every school record from the device (revoked device). Keeps the device id.
  Future<void> wipeAll() => transaction(() async {
        for (final table in _offlineTables) {
          await delete(table).go();
        }
        // The saved dashboard holds student names too.
        await (delete(localMetaEntries)..where((t) => t.key.like('dashboard:%'))).go();
      });

  /// Sign-out wipe: unsent records are only dropped when the user confirmed it.
  Future<void> wipeForSignOut({bool discardPending = false}) =>
      transaction(() async {
        final pending = await pendingCount();
        if (pending > 0 && !discardPending) throw PendingEventsException(pending);
        await wipeAll();
      });

  Future<String?> getMetaValue(String key) async {
    final row = await (select(localMetaEntries)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setMetaValue(String key, String value) async {
    await into(localMetaEntries).insertOnConflictUpdate(
      LocalMetaEntriesCompanion.insert(
        key: key,
        value: value,
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> deleteMetaValue(String key) async {
    await (delete(localMetaEntries)..where((t) => t.key.equals(key))).go();
  }
}

typedef DatabaseExecutorOpener = QueryExecutor Function(String encryptionKey);

/// Opens the encrypted local Drift database.
///
/// Always throws [LocalStorageDisabledOnWebException] on web (`isWeb == true`)
/// without touching [keyStore] or opening any local storage.
Future<AppDatabase> openAppDatabase({
  required DatabaseKeyStore keyStore,
  bool isWeb = kIsWeb,
  String databaseFileName = 'quran_school.db',
  DatabaseExecutorOpener? openExecutor,
}) async {
  if (isWeb) {
    throw const LocalStorageDisabledOnWebException();
  }
  final key = await keyStore.getOrCreateKey();
  final executor = openExecutor != null
      ? openExecutor(key)
      : openEncryptedPlatformExecutor(
          key,
          databaseFileName: databaseFileName,
        );
  return AppDatabase(executor);
}
