import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'secure_values.dart';

enum PinResult { ok, wrong, exhausted }

/// Local lock. The PIN is only a screen lock: the data stays protected by the
/// encrypted database, and after [maxAttempts] the password is required again.
class PinLock {
  const PinLock(this.values);
  final SecureValues values;

  static const maxAttempts = 5;
  static const _hashKey = 'quran_school_pin';
  static const _failuresKey = 'quran_school_pin_failures';

  Future<bool> get isSet async => await values.read(_hashKey) != null;

  Future<void> set(String pin) async {
    final random = Random.secure();
    final salt = base64Encode([for (var i = 0; i < 16; i++) random.nextInt(256)]);
    await values.write(_hashKey, '$salt:${_hash(salt, pin)}');
    await values.delete(_failuresKey);
  }

  Future<PinResult> check(String pin) async {
    final stored = (await values.read(_hashKey))?.split(':');
    if (stored != null && stored.length == 2 && _hash(stored[0], pin) == stored[1]) {
      await values.delete(_failuresKey);
      return PinResult.ok;
    }
    final failures = int.parse(await values.read(_failuresKey) ?? '0') + 1;
    await values.write(_failuresKey, '$failures');
    return failures >= maxAttempts ? PinResult.exhausted : PinResult.wrong;
  }

  Future<void> clear() async {
    await values.delete(_hashKey);
    await values.delete(_failuresKey);
  }

  static String _hash(String salt, String pin) => sha256.convert(utf8.encode('$salt:$pin')).toString();
}
