import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'database_key_store.dart';

/// Exposed for testing web vs native local storage behavior.
final isWebProvider = Provider<bool>((ref) => kIsWeb);

/// Secure key store provider (Android Keystore / iOS Keychain / Windows DPAPI).
final databaseKeyStoreProvider = Provider<DatabaseKeyStore>(
  (ref) => SecureDatabaseKeyStore(),
);

/// Local SQLCipher database provider.
///
/// Returns `null` on web (`kIsWeb`) so no student data is stored locally.
final localDatabaseProvider = FutureProvider<AppDatabase?>((ref) async {
  if (ref.watch(isWebProvider)) {
    return null;
  }
  final keyStore = ref.watch(databaseKeyStoreProvider);
  final db = await openAppDatabase(keyStore: keyStore, isWeb: false);
  ref.onDispose(db.close);
  return db;
});
