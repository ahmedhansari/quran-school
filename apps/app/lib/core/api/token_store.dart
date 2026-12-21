import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Access + rotating refresh token pair issued by `/api/v1/auth/*`.
class TokenPair {
  const TokenPair({
    required this.accessToken,
    required this.refreshToken,
  });

  final String accessToken;
  final String refreshToken;
}

/// Token persistence abstraction.
///
/// On native platforms, tokens live in OS secure storage via [SecureTokenStore].
/// On web (`kIsWeb`), [MemoryTokenStore] keeps tokens in memory only so no
/// sensitive auth or student data is persisted to browser storage.
abstract class TokenStore {
  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  Future<void> saveTokens(TokenPair pair);

  Future<void> clear();
}

/// In-memory token store (used on web and in unit tests).
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore({TokenPair? initialTokens})
      : _accessToken = initialTokens?.accessToken,
        _refreshToken = initialTokens?.refreshToken;

  String? _accessToken;
  String? _refreshToken;

  @override
  Future<String?> readAccessToken() async => _accessToken;

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<void> saveTokens(TokenPair pair) async {
    _accessToken = pair.accessToken;
    _refreshToken = pair.refreshToken;
  }

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
  }
}

/// Persists JWT + rotating refresh tokens in `flutter_secure_storage`.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String accessTokenKey = 'quran_school_access_token';
  static const String refreshTokenKey = 'quran_school_refresh_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readAccessToken() => _storage.read(key: accessTokenKey);

  @override
  Future<String?> readRefreshToken() => _storage.read(key: refreshTokenKey);

  @override
  Future<void> saveTokens(TokenPair pair) async {
    await _storage.write(key: accessTokenKey, value: pair.accessToken);
    await _storage.write(key: refreshTokenKey, value: pair.refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: accessTokenKey);
    await _storage.delete(key: refreshTokenKey);
  }
}

/// Returns a [MemoryTokenStore] on web (`kIsWeb`) and [SecureTokenStore] elsewhere.
TokenStore createDefaultTokenStore({bool isWeb = kIsWeb}) {
  return isWeb ? MemoryTokenStore() : SecureTokenStore();
}
