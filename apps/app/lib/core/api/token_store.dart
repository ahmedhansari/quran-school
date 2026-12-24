import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Access + rotating refresh token pair issued by `/api/v1/auth/*`.
class TokenPair {
  const TokenPair({required this.accessToken, required this.refreshToken});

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

  /// A short lease so that only one process (the app or the background sync) renews the session
  /// at a time. A rotated refresh token presented twice ends every session of the user, so the
  /// loser of this lease waits and then reads the pair the winner stored instead of refreshing.
  /// Returns false when the lease could not be taken before [wait] ran out.
  Future<bool> acquireRefreshLease(
    String owner, {
    Duration wait = const Duration(seconds: 15),
  }) async => true;

  Future<void> releaseRefreshLease(String owner) async {}
}

/// Lease bookkeeping shared by the stores: `owner|epochMillis`, stale after [leaseTtl].
const Duration leaseTtl = Duration(seconds: 30);

Future<bool> pollLease({
  required Future<String?> Function() read,
  required Future<void> Function(String value) write,
  required String owner,
  required Duration wait,
  DateTime Function() now = DateTime.now,
}) async {
  final deadline = now().add(wait);
  while (true) {
    final current = await read();
    var free = current == null;
    if (!free) {
      final at = int.tryParse(current.split('|').last) ?? 0;
      free =
          now().millisecondsSinceEpoch - at > leaseTtl.inMilliseconds ||
          current.startsWith('$owner|');
    }
    if (free) {
      await write('$owner|${now().millisecondsSinceEpoch}');
      // Read back: if another process wrote at the same moment, only one value survives.
      await Future<void>.delayed(const Duration(milliseconds: 30));
      if ((await read())?.startsWith('$owner|') ?? false) return true;
    }
    if (now().isAfter(deadline)) return false;
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }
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

  String? _lease;

  @override
  Future<bool> acquireRefreshLease(
    String owner, {
    Duration wait = const Duration(seconds: 15),
  }) => pollLease(
    read: () async => _lease,
    write: (v) async => _lease = v,
    owner: owner,
    wait: wait,
  );

  @override
  Future<void> releaseRefreshLease(String owner) async {
    if (_lease?.startsWith('$owner|') ?? false) {
      _lease = null;
    }
  }
}

/// Persists JWT + rotating refresh tokens in `flutter_secure_storage`.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String accessTokenKey = 'quran_school_access_token';
  static const String refreshTokenKey = 'quran_school_refresh_token';
  static const String leaseKey = 'quran_school_refresh_lease';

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

  @override
  Future<bool> acquireRefreshLease(
    String owner, {
    Duration wait = const Duration(seconds: 15),
  }) => pollLease(
    read: () => _storage.read(key: leaseKey),
    write: (v) => _storage.write(key: leaseKey, value: v),
    owner: owner,
    wait: wait,
  );

  @override
  Future<void> releaseRefreshLease(String owner) async {
    if ((await _storage.read(key: leaseKey))?.startsWith('$owner|') ?? false) {
      await _storage.delete(key: leaseKey);
    }
  }
}

/// Returns a [MemoryTokenStore] on web (`kIsWeb`) and [SecureTokenStore] elsewhere.
TokenStore createDefaultTokenStore({bool isWeb = kIsWeb}) {
  return isWeb ? MemoryTokenStore() : SecureTokenStore();
}
