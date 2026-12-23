import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/auth/session_controller.dart';
import 'package:quran_school_app/core/push/push_service.dart';

import '../../features/auth/fake_auth.dart';

class FakePush implements PushPlatform {
  String? value = 'fcm-1';
  int forgotten = 0;

  @override
  Future<String?> token() async => value;

  @override
  Future<void> forget() async => forgotten++;
}

void main() {
  late Device device;
  late FakePush push;
  late List<Object?> sent;
  var offline = false;
  late ProviderContainer container;

  setUp(() async {
    device = Device();
    push = FakePush();
    sent = [];
    offline = false;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        if (offline) return handler.reject(DioException.connectionError(requestOptions: options, reason: 'off'));
        sent.add('${options.method} ${options.path} ${options.data}');
        handler.resolve(Response(requestOptions: options, statusCode: 200));
      }));
    container = ProviderContainer(overrides: [
      ...device.overrides(),
      apiClientProvider.overrideWithValue(dio),
      pushPlatformProvider.overrideWithValue(push),
    ]);
    addTearDown(container.dispose);
    container.listen(pushRegistrationProvider, (_, _) {});
    await container.read(sessionProvider.notifier).restored;
  });
  tearDown(() => device.db.close());

  Future<void> signIn() async {
    await container.read(sessionProvider.notifier).signIn('0912345678', 'password-1');
    await container.read(sessionProvider.notifier).setPin('1234');
    await container.read(pushRegistrationProvider.future);
  }

  test('registers this device once the app is open', () async {
    expect(sent, isEmpty);
    await signIn();
    expect(sent, ['PUT /me/push-token {token: fcm-1, device_id: ${await device.db.deviceId()}}']);
  });

  test('stays quiet without Firebase, and offline is not an error', () async {
    push.value = null;
    await signIn();
    expect(sent, isEmpty);
    push.value = 'fcm-2';
    offline = true;
    container.invalidate(pushRegistrationProvider);
    await expectLater(container.read(pushRegistrationProvider.future), completes);
  });

  test('signing out or a withdrawn device drops the phone address even offline', () async {
    await signIn();
    device.api.logoutFails = true;
    await container.read(sessionProvider.notifier).signOut(discardPending: true);
    expect(push.forgotten, 1);
    await container.read(sessionProvider.notifier).deviceRevoked();
    expect(push.forgotten, 2);
  });
}
