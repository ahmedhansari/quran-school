import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage abstraction for the local SQLCipher database encryption key.
///
/// Production uses [SecureDatabaseKeyStore] backed by platform secure storage
/// (Android Keystore, iOS Keychain, Windows DPAPI). No key is ever hardcoded.
abstract class DatabaseKeyStore {
  static const String defaultStorageKey = 'quran_school_local_db_key';
  static const int _keyByteLength = 32; // 256-bit key

  Future<String?> readKey();

  Future<void> writeKey(String key);

  Future<void> deleteKey();

  /// Returns the persisted key, or generates and persists a new 256-bit hex key.
  Future<String> getOrCreateKey() async {
    final existing = await readKey();
    if (existing != null && existing.trim().isNotEmpty) {
      return existing;
    }
    final generated = _generateHexKey();
    await writeKey(generated);
    return generated;
  }

  static String _generateHexKey() {
    final random = Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < _keyByteLength; i++) {
      buffer.write(random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

/// Persists the SQLCipher key using `flutter_secure_storage`.
class SecureDatabaseKeyStore extends DatabaseKeyStore {
  SecureDatabaseKeyStore({
    FlutterSecureStorage? storage,
    this.storageKey = DatabaseKeyStore.defaultStorageKey,
  }) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final String storageKey;

  @override
  Future<String?> readKey() => _storage.read(key: storageKey);

  @override
  Future<void> writeKey(String key) =>
      _storage.write(key: storageKey, value: key);

  @override
  Future<void> deleteKey() => _storage.delete(key: storageKey);
}
