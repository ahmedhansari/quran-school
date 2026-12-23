import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../auth/session_controller.dart';
import '../db/database_providers.dart';

/// The phone's side of notifications. Only Android has one so far.
abstract interface class PushPlatform {
  /// The address notifications are sent to, or null when this build or device cannot receive them.
  Future<String?> token();

  /// Stops notifications reaching this installation.
  Future<void> forget();
}

/// Talks to Firebase through MainActivity, so the Windows and web builds carry no Firebase code.
class _AndroidPush implements PushPlatform {
  static const _channel = MethodChannel('quran_school/push');

  @override
  Future<String?> token() => _channel.invokeMethod<String>('token');

  @override
  Future<void> forget() => _channel.invokeMethod<void>('forget');
}

class _NoPush implements PushPlatform {
  @override
  Future<String?> token() async => null;

  @override
  Future<void> forget() async {}
}

final pushPlatformProvider = Provider<PushPlatform>(
  (ref) => !ref.watch(isWebProvider) && defaultTargetPlatform == TargetPlatform.android ? _AndroidPush() : _NoPush(),
);

/// Tells the server where to reach this device whenever the app is opened signed in. A failure is not
/// shown: the in-app inbox holds the same messages, and the next opening tries again.
final pushRegistrationProvider = FutureProvider<void>(
  (ref) async {
    if (ref.watch(sessionProvider) is! Ready) return;
    try {
      final db = await ref.read(localDatabaseProvider.future);
      final token = db == null ? null : await ref.read(pushPlatformProvider).token();
      if (token == null) return;
      await ref.read(apiClientProvider).put<Object?>('/me/push-token', data: {'token': token, 'device_id': await db!.deviceId()});
    } on Exception catch (e) {
      debugPrint('push registration skipped: ${e.runtimeType}');
    }
  },
  retry: (_, _) => null,
);
