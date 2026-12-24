import '../api/api_client.dart';
import '../db/app_database.dart';
import 'sync_api.dart';
import 'sync_engine.dart';

/// One sync without the app's UI: the entry point a background task (WorkManager on Android)
/// calls while the app is closed. It never touches the PIN lock or the foreground session state;
/// it only needs what the foreground sync already left on the device (the school id stored by the
/// last sync, the encrypted database, the tokens in secure storage).
///
/// Returns `null` when there is nothing to do: no school yet, or nothing waiting to be sent.
/// Session renewal goes through the lease in [TokenStore], so this and the running app never
/// present the same refresh token twice.
Future<SyncReport?> runBackgroundSync({
  required AppDatabase db,
  required TokenStore tokens,
  required String baseUrl,
  required String appVersion,
  SyncApi? api,
}) async {
  final schoolId = await db.syncValue('school_id');
  if (schoolId == null || await db.pendingCount() == 0) return null;
  final effectiveApi =
      api ??
      HttpSyncApi(
        createApiDio(
          config: ApiConfig(
            baseUrl: baseUrl,
            appVersion: appVersion,
            deviceIdProvider: db.deviceId,
            schoolIdProvider: () async => schoolId,
          ),
          tokenStore: tokens,
          // A background run only reports; the foreground app owns the session state and the update prompt.
          onUpdateRequired: (_) {},
          onSessionExpired: () async {},
        ),
      );
  return SyncEngine(
    db: db,
    api: effectiveApi,
    schoolId: schoolId,
    appVersion: appVersion,
  ).sync();
}
