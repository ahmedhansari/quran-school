import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../api/token_store.dart';
import '../db/app_database.dart';
import '../db/database_key_store.dart';
import 'background_sync.dart';
import 'sync_api.dart';

/// Unique name of the periodic Android sync task: registering it again replaces nothing.
const String backgroundSyncTaskName = 'quran_school_background_sync';

/// WorkManager's minimum period on Android.
const Duration backgroundSyncFrequency = Duration(minutes: 15);

const _baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:3000/api/v1',
);
const _appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

/// One background run: open the encrypted database, sync, always close it.
/// Returns `false` on any failure so WorkManager retries with its own back-off.
Future<bool> runBackgroundSyncTask({
  required Future<AppDatabase> Function() openDb,
  required TokenStore tokens,
  required String baseUrl,
  required String appVersion,
  SyncApi? api,
}) async {
  AppDatabase? db;
  try {
    db = await openDb();
    final report = await runBackgroundSync(
      db: db,
      tokens: tokens,
      baseUrl: baseUrl,
      appVersion: appVersion,
      api: api,
    );
    return report?.error == null;
  } catch (_) {
    return false;
  } finally {
    await db?.close();
  }
}

/// WorkManager entry point; runs in its own isolate, so it builds everything it needs itself.
@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, inputData) {
    if (task != backgroundSyncTaskName) return Future.value(true);
    return runBackgroundSyncTask(
      openDb: () => openAppDatabase(keyStore: SecureDatabaseKeyStore()),
      tokens: SecureTokenStore(),
      baseUrl: _baseUrl,
      appVersion: _appVersion,
    );
  });
}

/// Registers the periodic sync. Android only (never web, never other platforms).
Future<void> registerBackgroundSync() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  await Workmanager().initialize(backgroundSyncDispatcher);
  await Workmanager().registerPeriodicTask(
    backgroundSyncTaskName,
    backgroundSyncTaskName,
    frequency: backgroundSyncFrequency,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
}
