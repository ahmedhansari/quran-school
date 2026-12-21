import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import 'database_key_store.dart';
import 'db_executor_stub.dart'
    if (dart.library.io) 'db_executor_native.dart';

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

@DriftDatabase(tables: [LocalMetaEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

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
