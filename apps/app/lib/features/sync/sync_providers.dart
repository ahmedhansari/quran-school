import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/session_controller.dart';
import '../../core/db/database_providers.dart';
import '../../core/sync/sync_api.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_scheduler.dart';

class SyncStatus {
  const SyncStatus({required this.pending, required this.stale, required this.lastSyncAt});
  final int pending;
  final int stale;
  final DateTime? lastSyncAt;
}

/// Follows the local database. `null` on web, where nothing is stored.
final syncStatusProvider = StreamProvider<SyncStatus?>((ref) async* {
  final db = await ref.watch(localDatabaseProvider.future);
  if (db == null) {
    yield null;
    return;
  }
  yield* db
      .customSelect('SELECT 1', readsFrom: {db.outbox, db.syncStateEntries})
      .watch()
      .asyncMap((_) async => SyncStatus(
            pending: await db.pendingCount(),
            stale: await db.staleCount(DateTime.now()),
            lastSyncAt: await db.lastSyncAt(),
          ));
});

final onlineProvider = StreamProvider<bool>((ref) async* {
  bool isOnline(List<ConnectivityResult> results) => !results.contains(ConnectivityResult.none);
  final connectivity = Connectivity();
  yield isOnline(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(isOnline);
});

/// `null` until a school is signed in, and on web.
final syncEngineProvider = FutureProvider<SyncEngine?>((ref) async {
  final schoolId = ref.watch(activeSchoolIdProvider);
  final session = ref.watch(sessionProvider);
  // Only those who record may push and pull.
  final role = session is Ready ? session.membership?.role : null;
  if (schoolId == null || (role != 'teacher' && role != 'school_admin')) return null;
  final db = await ref.watch(localDatabaseProvider.future);
  if (db == null) return null;
  return SyncEngine(
    db: db,
    api: HttpSyncApi(ref.watch(apiClientProvider)),
    schoolId: schoolId,
    appVersion: ref.watch(apiConfigProvider).appVersion,
  );
});

final syncNowProvider = Provider<Future<SyncReport> Function()?>((ref) {
  final engine = ref.watch(syncEngineProvider).value;
  return engine?.sync;
});

/// Automatic sync while the app is running; watched once by the app root.
final syncSchedulerProvider = Provider<SyncScheduler?>((ref) {
  final engine = ref.watch(syncEngineProvider).value;
  if (engine == null) return null;
  final connectivity = Connectivity();
  final scheduler = SyncScheduler(
    run: engine.sync,
    online: connectivity.onConnectivityChanged.map((r) => !r.contains(ConnectivityResult.none)),
  )..start();
  ref.onDispose(scheduler.dispose);
  return scheduler;
});
