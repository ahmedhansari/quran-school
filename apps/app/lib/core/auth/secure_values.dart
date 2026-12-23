import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small secrets kept in the OS secure storage (never on web).
abstract interface class SecureValues {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class KeychainValues implements SecureValues {
  const KeychainValues([this._storage = const FlutterSecureStorage()]);
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class MemorySecureValues implements SecureValues {
  final _values = <String, String>{};

  bool get isEmpty => _values.isEmpty;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}
